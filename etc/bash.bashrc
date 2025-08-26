#!/bin/bash

[ -n "$TERM" ] && [ -r /etc/motd ] && cat /etc/motd && echo -e "$(cat /etc/keyros_warnings)"
