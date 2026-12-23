ARG BASE_CONTAINER=unidata/unidata-standard:2026Aug13_175701_dfae
FROM $BASE_CONTAINER

ENV DEFAULT_ENV_NAME=ams27sat \
    LIBGL_ALWAYS_SOFTWARE=1 \
    EDITOR=nano \
    VISUAL=nano

LABEL maintainer="Unidata <support-gateway@unidata.ucar.edu>"

USER root
RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        dbus-x11 xfce4 xfce4-terminal mousepad xubuntu-icon-theme \
        xorg tigervnc-standalone-server xauth fonts-dejavu-core libgl1-mesa-dri && \
    rm -rf /var/lib/apt/lists/* && \
    rm -f /etc/xdg/autostart/*polkit*.desktop

# Remove the inherited sidecar launcher. The desktop proxy registers its own.
RUN rm -f /usr/local/bin/before-notebook.d/setup-unidata-desktop.sh \
          /usr/local/share/applications/IDV.desktop \
          /usr/local/share/applications/cave.desktop \
          /etc/jupyter/jupyter_server_proxy_config.py && \
    sed -i '/^# Begin Jupyter Server Proxy Config$/,/^# End Jupyter Server Proxy Config$/d' \
        /etc/jupyter/jupyter_server_config.py

USER $NB_UID

# Install alongside Jupyter Server in base, outside the workshop kernel.
RUN python -m pip install --no-cache-dir jupyter-remote-desktop-proxy

COPY environment.yaml /tmp/cluster_environment.yaml
RUN mamba env update \
    -n unidata-standard \
    -f /tmp/cluster_environment.yaml && \
    mamba clean --all -f -y && \
    conda rename -n unidata-standard $DEFAULT_ENV_NAME
