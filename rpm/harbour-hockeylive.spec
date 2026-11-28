Name: harbour-hockeylive
Summary: Hockey Live - EHL resultattavle, tabell, terminliste og statistikk
Version: 1.0.0
Release: 1
License: MIT
URL: https://github.com/frankps/harbour-hockeylive
Source0: %{name}-%{version}.tar.gz
Requires: sailfishsilica-qt5 >= 0.10.9
Requires: libsailfishapp-launcher

# pure QML app - no debuginfo, gzip payload for maximum rpm compatibility
%define debug_package %{nil}
%define _binary_payload w9.gzdio

%description
Hockey Live shows the Norwegian top ice hockey league (EHL): live
scoreboard, standings, schedule, match details (goals, assists, penalties)
and player/goalie statistics, with team logos. Norwegian Bokmål and English.
Data comes from live.hockey.no (Norges Ishockeyforbund). Unofficial app.

%prep
%setup -q

%build
# nothing to compile - QML only app

%install
rm -rf %{buildroot}
mkdir -p %{buildroot}/usr/share/applications
mkdir -p %{buildroot}/usr/share/%{name}
install -m 644 %{name}.desktop %{buildroot}/usr/share/applications/%{name}.desktop
for s in 86x86 108x108 128x128 172x172; do
    install -D -m 644 icons/$s/%{name}.png %{buildroot}/usr/share/icons/hicolor/$s/apps/%{name}.png
done
cp -r qml %{buildroot}/usr/share/%{name}/
find %{buildroot}/usr/share/%{name} -type d -exec chmod 755 {} +
find %{buildroot}/usr/share/%{name} -type f -exec chmod 644 {} +

%files
%defattr(-,root,root,-)
/usr/share/applications/%{name}.desktop
/usr/share/icons/hicolor/*/apps/%{name}.png
/usr/share/%{name}

%changelog
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.0.0
- First release: live scoreboard, standings, schedule, match details and
  player/goalie statistics for EHL with team logos
- Norwegian Bokmål and English user interface
