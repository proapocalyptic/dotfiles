
#!/bin/bash

wl-paste --no-newline > ~/.tmp/storage && wl-paste --primary --no-newline | sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' | tr -d '\n' | wl-copy && clipse-linux-wayland-amd64 --auto-paste && wl-copy < ~/.tmp/storage
