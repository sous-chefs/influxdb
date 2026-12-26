# frozen_string_literal: true

require 'json'

provides :influxdb_config
unified_mode true

property :config_path, String, default: '/etc/influxdb3/influxdb3-core.conf'
property :object_store, String, default: 'file'
property :data_dir, String, default: '/var/lib/influxdb3/data'
property :plugin_dir, String, default: '/var/lib/influxdb3/plugins'
property :node_id, String, default: 'primary-node'
property :settings, Hash, default: {}
property :owner, String, default: 'root'
property :group, String, default: 'root'
property :mode, String, default: '0644'

default_action :create

action :create do
  validate_settings!
  rendered = config_content

  directory ::File.dirname(new_resource.config_path) do
    owner new_resource.owner
    group new_resource.group
    mode '0755'
    recursive true
  end

  file new_resource.config_path do
    content rendered
    owner new_resource.owner
    group new_resource.group
    mode new_resource.mode
  end
end

action :delete do
  file new_resource.config_path do
    action :delete
  end
end

action_class do
  RESERVED_SETTINGS = %w(object-store data-dir plugin-dir node-id).freeze

  def config_content
    lines = [
      '# Managed by Chef. Local changes will be overwritten.',
      setting_line('object-store', new_resource.object_store),
      setting_line('data-dir', new_resource.data_dir),
      setting_line('plugin-dir', new_resource.plugin_dir),
      setting_line('node-id', new_resource.node_id),
    ]

    sorted_settings(new_resource.settings).each do |key, value|
      lines << setting_line(key.to_s, value)
    end

    "#{lines.join("\n")}\n"
  end

  def setting_line(key, value)
    parts = key.split('.', -1)
    raise Chef::Exceptions::ValidationFailed, 'Empty InfluxDB setting name' if parts.empty? || parts.any?(&:empty?)

    name = parts.map { |part| part.match?(/\A[a-zA-Z0-9_-]+\z/) ? part : toml_value(part) }.join('.')
    "#{name} = #{toml_value(value)}"
  end

  def sorted_settings(settings)
    pairs = settings.map { |key, value| [key.to_s, value] }
    keys = pairs.map(&:first)
    if keys.uniq.size != keys.size || keys.any? { |key| keys.any? { |other| other.start_with?("#{key}.") } }
      raise Chef::Exceptions::ValidationFailed, 'Duplicate or conflicting InfluxDB settings'
    end

    pairs.sort_by(&:first)
  end

  def toml_value(value)
    case value
    when String
      JSON.generate(value).gsub("\u007F") { '\u007F' }
    when Hash
      fields = sorted_settings(value).map { |key, item| setting_line(key, item) }
      "{ #{fields.join(', ')} }"
    when Integer
      raise Chef::Exceptions::ValidationFailed, 'Integer outside TOML signed 64-bit range' unless value.between?(-(2**63), (2**63) - 1)

      value.to_s
    when Float
      raise Chef::Exceptions::ValidationFailed, 'Expected a finite InfluxDB number' unless value.finite?

      value.to_s
    when true, false
      value.to_s
    when Array
      "[#{value.map { |item| toml_value(item) }.join(', ')}]"
    else
      raise Chef::Exceptions::ValidationFailed, "Unsupported InfluxDB config value #{value.class}"
    end
  end

  def validate_settings!
    conflicts = new_resource.settings.keys.map { |key| key.to_s.split('.').first } & RESERVED_SETTINGS
    return if conflicts.empty?

    raise Chef::Exceptions::ValidationFailed,
          "settings must not override explicit properties: #{conflicts.sort.join(', ')}"
  end
end
