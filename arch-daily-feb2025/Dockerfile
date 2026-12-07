FROM archlinux:base

LABEL org.opencontainers.image.source="https://github.com/seantallen/wsl-environments"

COPY nsswitch.conf /etc/nsswitch.conf
COPY pacman.conf /etc/pacman.conf
COPY wsl.conf /etc/wsl.conf

# Remove dead community repo from pacman if it is still there in the image
RUN sed -i '/^\[community\]/,/^$/d' /etc/pacman.conf

# We need to have docker set as group 107 for docker in docker with
# my dev-enviroments to work
RUN groupadd -g 107 docker

RUN echo "en_US.UTF-8 UTF-8" >> /etc/locale.gen \
 && locale-gen

RUN pacman -Syyu --noconfirm \
 && pacman -S --noconfirm \
  man \
  man-pages \
  7zip \
  age \
  atuin \
  base-devel \
  cdrtools \
  clang \
  cloud-image-utils \
  cmake \
  curl \
  diffutils \
  dnsutils \
  docker \
  docker-buildx \
  expect \
  fd \
  fish \
  fisher \
  fzf \
  git \
  git-delta \
  github-cli \
  gitleaks \
  gnupg \
  helix \
  htop \
  imagemagick \
  inetutils \
  jq \
  lldb \
  lsof \
  make \
  openbsd-netcat \
  openai-codex \
  openssh \
  openssl \
  pcre2 \
  perf \
  poppler \
  qemu-base \
  ripgrep \
  rsync \
  shellcheck \
  starship \
  strace \
  sudo \
  systemd \
  ttf-jetbrains-mono \
  unzip \
  valgrind \
  vegeta \
  vim \
  websocat \
  wget \
  which \
  yadm \
  yazi \
  zoxide

# Fix slow docker startup in WSL by removing network-online.target dependency
RUN sed -i 's/After=network-online.target /After=/' /usr/lib/systemd/system/docker.service \
 && sed -i 's/Wants=network-online.target /Wants=/' /usr/lib/systemd/system/docker.service

RUN groupadd sean \
 && useradd -ms /usr/bin/fish -d /home/sean -G adm,docker,kvm,wheel -g sean sean \
 && echo "sean:password" | chpasswd

COPY --chmod=0755 setup-zulip-listener /usr/local/bin/setup-zulip-listener
COPY zulip-listener.fish /etc/fish/conf.d/zulip-listener.fish

USER sean

RUN /usr/local/bin/setup-zulip-listener

 RUN mkdir -p ~/code/ponylang ~/code/seantallen ~/code/seantallen-org \
    ~/bin ~/pony-scratch ~/tmp \
  && mkdir -p -m 700 ~/.config/sops/age ~/.ssh

WORKDIR /home/sean/tmp

# vim numbers plugin
RUN git clone https://github.com/b3niup/numbers.vim.git ~/.vim/pack/numbers/start/numbers

# vim pony syntax highlighting plugin
RUN git clone https://github.com/dleonard0/pony-vim-syntax.git ~/.vim/pack/pony-vim-syntax/start/pony-vim-syntax

# scooter find/replace
RUN wget https://github.com/thomasschafer/scooter/releases/download/v0.8.4/scooter-v0.8.4-x86_64-unknown-linux-musl.tar.gz \
  && tar xf scooter* \
  && mv scooter /home/sean/bin/

WORKDIR /home/sean

RUN rm -rf /home/sean/tmp/*

RUN yadm clone https://github.com/SeanTAllen/yadm-dotfiles.git \
 && yadm checkout /home/sean \
 && fish -c "fisher install jethrokuan/z"

RUN ln -s /usr/sbin/pinentry-tty ~/bin/pinentry-tty

RUN curl -fsSL https://claude.ai/install.sh | bash
