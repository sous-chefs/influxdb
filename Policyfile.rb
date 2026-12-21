# frozen_string_literal: true

name 'influxdb'

default_source :supermarket

run_list 'test::default'

# gpg 2.1.1 includes yum-epel::default on RPM hosts. Version 6 removed it.
cookbook 'yum-epel', '~> 5.0'

cookbook 'influxdb', path: '.'
cookbook 'test', path: './test/cookbooks/test'

Dir.children('./test/cookbooks/test/recipes').grep(/\.rb\z/).sort.each do |recipe|
  recipe_name = File.basename(recipe, '.rb')

  named_run_list recipe_name.to_sym, "test::#{recipe_name}"
end
