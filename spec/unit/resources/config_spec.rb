# frozen_string_literal: true

require 'spec_helper'

describe 'influxdb_config' do
  step_into :influxdb_config
  platform 'ubuntu', '24.04'

  context 'with default properties' do
    recipe do
      influxdb_config 'default'
    end

    it { is_expected.to create_directory('/etc/influxdb3') }

    it do
      is_expected.to create_file('/etc/influxdb3/influxdb3-core.conf').with(
        owner: 'root',
        group: 'root',
        mode: '0644'
      )
    end

    it { is_expected.to render_file('/etc/influxdb3/influxdb3-core.conf').with_content('object-store = "file"') }
    it { is_expected.to render_file('/etc/influxdb3/influxdb3-core.conf').with_content('data-dir = "/var/lib/influxdb3/data"') }
    it { is_expected.to render_file('/etc/influxdb3/influxdb3-core.conf').with_content('plugin-dir = "/var/lib/influxdb3/plugins"') }
    it { is_expected.to render_file('/etc/influxdb3/influxdb3-core.conf').with_content('node-id = "primary-node"') }
  end

  context 'with additional settings' do
    recipe do
      influxdb_config 'default' do
        node_id 'node-a'
        settings(
          'http-bind' => '0.0.0.0:8181',
          'num-threads' => 4,
          'disable-telemetry' => true,
          'allowed-origins' => ['https://example.com']
        )
      end
    end

    it { is_expected.to render_file('/etc/influxdb3/influxdb3-core.conf').with_content('node-id = "node-a"') }
    it { is_expected.to render_file('/etc/influxdb3/influxdb3-core.conf').with_content('http-bind = "0.0.0.0:8181"') }
    it { is_expected.to render_file('/etc/influxdb3/influxdb3-core.conf').with_content('num-threads = 4') }
    it { is_expected.to render_file('/etc/influxdb3/influxdb3-core.conf').with_content('disable-telemetry = true') }
    it { is_expected.to render_file('/etc/influxdb3/influxdb3-core.conf').with_content('allowed-origins = ["https://example.com"]') }
  end

  context 'delete action' do
    recipe do
      influxdb_config 'default' do
        action :delete
      end
    end

    it { is_expected.to delete_file('/etc/influxdb3/influxdb3-core.conf') }
  end

  context 'structured settings' do
    recipe do
      influxdb_config 'default' do
        settings(
          'tags' => { 'site name' => 'ryū', enabled: false },
          counts: [1, 2],
          'storage.region' => "west\u007F",
          'notes' => "line\n👍"
        )
      end
    end

    let(:text) { chef_run.file('/etc/influxdb3/influxdb3-core.conf').content }

    it { expect(text).to include('tags = { enabled = false, "site name" = "ryū" }') }
    it { expect(text).to include('storage.region = "west\u007F"') }
    it { expect(text).to include('notes = "line\n👍"') }
    it { expect(text.index('counts = [1, 2]')).to be < text.index('notes =') }
  end

  [
    { 'bad' => Float::INFINITY },
    { 'bad' => 2**63 },
    { 'bad' => nil },
    { 'node-id' => 'duplicate' },
  ].each do |options|
    context "invalid settings #{options}" do
      recipe do
        influxdb_config 'default' do
          settings options
        end
      end

      it { expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed) }
    end
  end

  context 'server settings' do
    recipe do
      influxdb_config 'default' do
        http_bind '127.0.0.1:8181'
        tls_cert '/etc/tls/public.pem'
        tls_key '/etc/tls/private.pem'
        tls_minimum_version 'tls-1.3'
        disable_telemetry_upload false
        log_filter 'warn'
      end
    end

    let(:text) { chef_run.file('/etc/influxdb3/influxdb3-core.conf').content }

    it { expect(text).to include('http-bind = "127.0.0.1:8181"') }
    it { expect(text).to include('tls-cert = "/etc/tls/public.pem"', 'tls-key = "/etc/tls/private.pem"') }
    it { expect(text).to include('tls-minimum-version = "tls-1.3"') }
    it { expect(text).to include('disable-telemetry-upload = false') }
    it { expect(text).to include('log-filter = "warn"') }
  end

  context 'incomplete TLS settings' do
    recipe do
      influxdb_config 'default' do
        tls_cert '/etc/tls/public.pem'
      end
    end

    it { expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed, /tls_key/) }
  end

  context 'overlapping server settings' do
    recipe do
      influxdb_config 'default' do
        http_bind '127.0.0.1:8181'
        settings 'http-bind' => '127.0.0.1:3000'
      end
    end

    it { expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed, /http-bind/) }
  end
end
