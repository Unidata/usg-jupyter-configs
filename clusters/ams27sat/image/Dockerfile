ARG BASE_CONTAINER=unidata/unidata-standard:2026Aug13_175701_dfae
FROM $BASE_CONTAINER

ENV DEFAULT_ENV_NAME=ams27sat \
    EDITOR=nano \
    VISUAL=nano

LABEL maintainer="Unidata <support-gateway@unidata.ucar.edu>"

# Keep the virtual desktop proxy without the IDV and CAVE launchers.
USER root
RUN rm -f /usr/local/bin/before-notebook.d/setup-unidata-desktop.sh \
          /usr/local/share/applications/IDV.desktop \
          /usr/local/share/applications/cave.desktop && \
    sed -i 's/NSF Unidata Desktop for IDV and AWIPS CAVE/NSF Unidata Desktop/g' \
        /etc/jupyter/jupyter_server_proxy_config.py \
        /etc/jupyter/jupyter_server_config.py
USER $NB_UID

COPY environment.yaml /tmp/cluster_environment.yaml
RUN mamba env update \
    -n unidata-standard \
    -f /tmp/cluster_environment.yaml && \
    mamba clean --all -f -y && \
    conda rename -n unidata-standard $DEFAULT_ENV_NAME
