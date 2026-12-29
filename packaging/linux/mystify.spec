%global debug_package %{nil}
%{!?mystify_version: %global mystify_version 0.9.7}
%{!?mystify_release: %global mystify_release 1}

Name:           mystify
Version:        %{mystify_version}
Release:        %{mystify_release}%{?dist}
Summary:        Fast, native Spotify client GPU-rendered in Rust

License:        MIT
URL:            https://github.com/RachidImiche/Mystify
Source0:        %{name}-%{version}.tar.gz

ExclusiveArch:  x86_64 aarch64

BuildRequires:  desktop-file-utils

Requires:       hicolor-icon-theme
Requires:       vulkan-loader
Requires:       libxkbcommon
Requires:       libxkbcommon-x11
Requires:       libwayland-client
Requires:       libwayland-cursor
Requires:       libX11
Requires:       libxcb
Requires:       libXcursor
Requires:       libXi
Requires:       libXrandr
Requires:       xdg-utils

Recommends:     mesa-vulkan-drivers
Recommends:     zenity
Recommends:     wl-clipboard

%description
Mystify is an independent desktop client for your Spotify library and local
music collection, written from the ground up in Rust and GPU-rendered with
wgpu (rust-glass) without Electron or Chromium.

%prep
%setup -q

%build
# Binary is built by Cargo ahead of rpmbuild so Cargo.lock and CI caches are preserved.

%install
install -Dm755 Mystify %{buildroot}%{_bindir}/Mystify
ln -s Mystify %{buildroot}%{_bindir}/mystify
install -Dm644 mystify.desktop %{buildroot}%{_datadir}/applications/mystify.desktop
install -Dm644 logo-256.png %{buildroot}%{_datadir}/icons/hicolor/256x256/apps/mystify.png
install -Dm644 icon-64.png %{buildroot}%{_datadir}/icons/hicolor/64x64/apps/mystify.png

%check
desktop-file-validate %{buildroot}%{_datadir}/applications/mystify.desktop

%files
%license LICENSE
%doc README.md RELEASE_NOTES.md
%{_bindir}/Mystify
%{_bindir}/mystify
%{_datadir}/applications/mystify.desktop
%{_datadir}/icons/hicolor/256x256/apps/mystify.png
%{_datadir}/icons/hicolor/64x64/apps/mystify.png

%changelog
* Tue Dec 29 2026 RachidImiche <RachidImiche@users.noreply.github.com> - 0.9.7-1
- Initial Fedora RPM package for Mystify
