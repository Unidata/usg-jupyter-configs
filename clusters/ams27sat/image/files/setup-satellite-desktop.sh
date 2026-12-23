#!/bin/bash
# Link to executable system launchers without overwriting participants' files.
mkdir -p "$HOME/Desktop"
for launcher in spectral-viewer.desktop irs-multispectral.desktop; do
    if [ ! -e "$HOME/Desktop/$launcher" ] && [ ! -L "$HOME/Desktop/$launcher" ]; then
        ln -s "/usr/local/share/applications/$launcher" "$HOME/Desktop/$launcher"
    fi
done
