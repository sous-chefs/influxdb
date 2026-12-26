# frozen_string_literal: true

name             'influxdb'
maintainer       'Sous Chefs'
maintainer_email 'help@sous-chefs.org'
license          'Apache-2.0'
description      'Provides custom resources for installing and configuring InfluxDB 3 Core'
version          '1.0.0'
chef_version     '>= 15.3'

source_url 'https://github.com/sous-chefs/influxdb'
issues_url 'https://github.com/sous-chefs/influxdb/issues'

# gpg_install declares yum_epel even when its platform guard skips the action.
depends 'gpg', '>= 3.0'
depends 'yum-epel', '>= 6.0'

supports 'almalinux', '>= 8.0'
supports 'amazon', '>= 2023.0'
supports 'centos_stream', '>= 9.0'
supports 'debian', '>= 12.0'
supports 'fedora'
supports 'oracle', '>= 8.0'
supports 'redhat', '>= 8.0'
supports 'rocky', '>= 8.0'
supports 'ubuntu', '>= 22.04'
