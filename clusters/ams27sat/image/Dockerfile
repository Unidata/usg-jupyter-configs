ARG BASE_CONTAINER=unidata/unidata-standard:2026Aug13_175701_dfae
FROM $BASE_CONTAINER

ENV DEFAULT_ENV_NAME=unidata-standard \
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

ARG SATELLITES_REV=82e6431c594ebc5409222e1e64dab9df656aa0e8
RUN mkdir -p /opt/next-gen-satellites && \
    cd /opt/next-gen-satellites && \
    curl -fsSL "https://codeload.github.com/wagnertim/next-gen-satellites/tar.gz/$SATELLITES_REV" \
        -o /tmp/satellites.tar.gz && \
    tar -xzf /tmp/satellites.tar.gz --strip-components=1 && \
    rm /tmp/satellites.tar.gz && \
    sed -i 's|"Select IRS LAC4 Directory")|"Select IRS LAC4 Directory", "/share/storm_20261023_subset/lac4")|' irs_multispectral.py && \
    ln -s /share/storm_20261023_subset storm_20261023_subset

COPY --chmod=755 files/*.desktop /usr/local/share/applications/
COPY files/*.svg /usr/local/share/icons/
COPY --chmod=755 files/setup-satellite-desktop.sh /usr/local/bin/before-notebook.d/

# Disable automatic Conda kernel discovery and expose only the
# python3 kernel backed by the unidata-standard environment.
RUN printf '\n%s\n' \
    "c.ServerApp.kernel_spec_manager_class = 'jupyter_client.kernelspec.KernelSpecManager'" \
    "c.KernelSpecManager.allowed_kernelspecs = {'python3'}" \
    >> /etc/jupyter/jupyter_server_config.py

USER $NB_UID

# Install alongside Jupyter Server in base, outside the workshop kernel.
RUN python -m pip install --no-cache-dir jupyter-remote-desktop-proxy

COPY environment.yaml /tmp/cluster_environment.yaml
RUN mamba env update \
    -n "$DEFAULT_ENV_NAME" \
    -f /tmp/cluster_environment.yaml && \
    mamba clean --all -f -y && \
    "$CONDA_DIR/envs/$DEFAULT_ENV_NAME/bin/python" -m ipykernel install \
        --prefix "$CONDA_DIR" --name python3 --display-name "Python 3 (Unidata Standard)"

# Check both viewers with the same interpreter used by the desktop shortcuts.
RUN cd /opt/next-gen-satellites && \
    /opt/conda/envs/$DEFAULT_ENV_NAME/bin/python -B -c "import spectral_viewer, irs_multispectral"

COPY files/update_material.ipynb /update_material.ipynb
