ARG DEBIAN_VERSION=13.8
ARG HERMES_VERSION=0.23.6


FROM docker.io/gautada/hermes:${HERMES_VERSION}

# ╭――――――――――――――――――╮
# │ METADATA         │
# ╰――――――――――――――――――╯
LABEL org.opencontainers.image.title="nyxcalder"
LABEL org.opencontainers.image.description="A specific agent harness: Nyx Calder - Software Engineer"
LABEL org.opencontainers.image.url="https://hub.docker.com/r/gautada/nyxcalder"
LABEL org.opencontainers.image.source="https://github.com/gautada/nyxcalder"
LABEL org.opencontainers.image.license="Liscense"

# ╭――――――――――――――――――╮
# │ PACKAGES         │
# ╰――――――――――――――――――╯
USER root
RUN apt-get update \
 && apt-get upgrade --yes \
 && apt-get install --yes --no-install-recommends \
      gh podman shellcheck \
 && apt-get clean \
 && rm -rf /var/lib/apt/lists/*

# ╭――――――――――――――――――――╮
# │ USER               │
# ╰――――――――――――――――――――╯
# Rename the base user to this container user.
# Follows the same pattern as other gautada containers.
ARG OLDUSER=hermes
ARG USER=nyx
RUN /usr/sbin/usermod -l $USER $OLDUSER \
 && /usr/sbin/usermod -d /home/$USER -m $USER \
 && /usr/sbin/groupmod -n $USER $OLDUSER \
 && PASSWORD="$(openssl rand -base64 32 | tr -dc 'A-Za-z0-9' | head -c 24)" \
 && printf '%s:%s\n' "$USER" "$PASSWORD" | /usr/sbin/chpasswd
# Install the user crontab from the base image template (gautada/debian
# provides /etc/crontab.debian but no longer installs it — see debian#96).
RUN /usr/bin/crontab -u $USER /etc/crontab.debian

# ╭――――――――――――――――――――╮
# │ APPLICATION        │
# ╰――――――――――――――――――――╯
WORKDIR /home/${USER}
RUN ln -fsv /mnt/volumes/configuration/_gitconfig .gitconfig
COPY mnt/volumes/configuration/podman-connections.json /mnt/volumes/configuration/podman-connections.json
WORKDIR /home/${USER}/.config/containers
RUN ln -fsv /mnt/volumes/configuration/podman-connections.json \
           podman-connections.json

# ╭――――――――――――――――――――╮
# │ VERIFY             │
# ╰――――――――――――――――――――╯
# hadolint ignore=DL3059
RUN podman --version && podman --remote system connection list

# ╭――――――――――――――――――――╮
# │ CONTRACT           │
# ╰――――――――――――――――――――╯
# validate-consumer greps the Containerfile source for these paths.
# The binaries are inherited from the gautada/debian base via symlinks.
# hadolint ignore=DL3059
RUN test -x /usr/bin/container-test && test -x /usr/bin/container-version

# ╭――――――――――――――――――――╮
# │ SERVICES           │
# ╰――――――――――――――――――――╯
# The hermes base image ships both s6 services (gateway, dashboard) in a down
# state. Remove the down file for the services this agent needs at boot.
# hadolint ignore=DL3059
RUN rm /etc/services.d/dashboard/down

# ╭――――――――――――――――――――╮
# │ CONFIG             │
# ╰――――――――――――――――――――╯
ENV HERMES_WRITE_SAFE_ROOT=/home/${USER}/.hermes
WORKDIR /home/${USER}
RUN chown -R ${USER}:${USER} /home/${USER}
# hadolint ignore=DL3002
USER root
