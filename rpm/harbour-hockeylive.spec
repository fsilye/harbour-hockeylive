Name: harbour-hockeylive
Summary: Hockey Live - EHL og Liiga: resultattavle, tabell, terminliste og statistikk
Version: 1.1.0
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
Hockey Live shows the Norwegian (EHL) and Finnish (Liiga) top ice hockey
leagues: live scoreboard, standings, schedule, match details (goals,
assists, penalties) and player statistics, with team logos. Norwegian
Bokmål, English and Finnish. Data comes from live.hockey.no (Norges
Ishockeyforbund) and liiga.fi. Unofficial app.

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
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.1.0
- Liiga (Finland): scoreboard, standings, schedule, game details and player
  statistics from liiga.fi/api/v2, with team logos
- Choose the league in Settings or from the scoreboard pull-down menu
- Choose the league shown on the cover (same as app, EHL or Liiga)
- Finnish user interface
- Standings: column titles stay visible while scrolling
* Sat Nov 28 2026 Frank PS <frankps@github> - 1.0.0
- First release: live scoreboard, standings, schedule, match details and
  player/goalie statistics for EHL with team logos
- Norwegian Bokmål and English user interface
