#!/usr/bin/env bash

# Copyright (c) 2021-2025 community-scripts ORG
# Author: ai-Ev1lC0rP
# License: MIT | https://github.com/community-scripts/ProxmoxVE/raw/main/LICENSE
# Source: https://smashing.github.io/

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

msg_info "Installing Dependencies"
$STD apt-get install -y \
  curl \
  wget \
  gnupg2 \
  ca-certificates \
  build-essential \
  git \
  ruby \
  ruby-dev \
  rubygems \
  bundler \
  nodejs \
  npm
msg_ok "Installed Dependencies"

msg_info "Installing Smashing Dashboard"
gem install smashing
msg_ok "Installed Smashing Gem"

msg_info "Creating Smashing Project"
mkdir -p /opt
cd /opt
smashing new smashing
cd smashing
bundle install
msg_ok "Created Smashing Project"

msg_info "Configuring Smashing"
# Create a custom config to listen on all interfaces
cat <<EOF > config.ru
require 'dashing'

configure do
  set :auth_token, 'YOUR_AUTH_TOKEN'
  set :protection, :except => :frame_options
  set :port, 3030
  set :bind, '0.0.0.0'
end

map Sinatra::Application.assets_prefix do
  run Sinatra::Application.sprockets
end

run Sinatra::Application
EOF

# Update Gemfile to include thin for better performance
echo 'gem "thin"' >> Gemfile
bundle install
msg_ok "Configured Smashing"

msg_info "Creating Systemd Service"
cat <<EOF >/etc/systemd/system/smashing.service
[Unit]
Description=Smashing Dashboard
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/smashing
ExecStart=/usr/local/bin/smashing start
Restart=always
RestartSec=10
Environment=PATH=/usr/local/bin:/usr/bin:/bin
Environment=RACK_ENV=production

[Install]
WantedBy=multi-user.target
EOF
msg_ok "Created Systemd Service"

msg_info "Starting and Enabling Smashing Service"
systemctl daemon-reload
systemctl enable --now smashing
msg_ok "Started and Enabled Smashing Service"

msg_info "Creating Sample Dashboard Configuration"
cat <<EOF > /opt/smashing/dashboards/sample.erb
<% content_for :title do %>My Awesome Dashboard<% end %>

<div class="gridster">
  <ul>
    <li data-row="1" data-col="1" data-sizex="2" data-sizey="1">
      <div data-id="welcome" data-view="Text" data-title="Hello" data-text="This is your Smashing Dashboard!" data-moreinfo="Congratulations!"></div>
    </li>

    <li data-row="1" data-col="3" data-sizex="1" data-sizey="1">
      <div data-id="synergy" data-view="Meter" data-title="Synergy" data-min="0" data-max="100"></div>
    </li>

    <li data-row="2" data-col="1" data-sizex="2" data-sizey="1">
      <div data-id="buzzwords" data-view="List" data-unordered="true" data-title="Buzzwords" data-moreinfo="# of times said this week"></div>
    </li>

    <li data-row="2" data-col="3" data-sizex="1" data-sizey="1">
      <div data-id="karma" data-view="Number" data-title="Karma" data-moreinfo="Kudos given"></div>
    </li>

    <li data-row="3" data-col="1" data-sizex="1" data-sizey="1">
      <div data-id="valuation" data-view="Number" data-title="Current Valuation" data-moreinfo="In billions" data-prefix="$"></div>
    </li>

    <li data-row="3" data-col="2" data-sizex="2" data-sizey="1">
      <div data-id="convergence" data-view="Graph" data-title="Convergence" style="background-color:#47bbb3;"></div>
    </li>
  </ul>
</div>
EOF
msg_ok "Created Sample Dashboard"

motd_ssh
root
customize

msg_info "Cleaning up"
$STD apt-get -y autoremove
$STD apt-get -y autoclean
msg_ok "Cleaned"