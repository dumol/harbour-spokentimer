Name:       harbour-spokentimer
Summary:    Countdown timer that says the time out loud
Version:    0.7.0
Release:    1
License:    MIT
BuildArch:  noarch
Source0:    %{name}-%{version}.tar.gz

Requires:   sailfishsilica-qt5 >= 0.10.9
Requires:   libsailfishapp-launcher
Requires:   libkeepalive
Requires:   nemo-qml-plugin-configuration-qt5
Requires:   nemo-qml-plugin-notifications-qt5
Requires:   qt5-qtdeclarative-import-multimedia

%description
A configurable countdown timer for Sailfish OS that says out loud at regular
times how much time has passed.
It counts down from 2 minutes and speaks every minute, and both can be changed.

%prep
%setup -q

%build

%install
rm -rf %{buildroot}
install -d %{buildroot}%{_datadir}/%{name}
cp -r qml voice %{buildroot}%{_datadir}/%{name}/
sed -i 's/@VERSION@/%{version}/' %{buildroot}%{_datadir}/%{name}/qml/pages/AboutPage.qml
install -D -m 644 %{name}.desktop %{buildroot}%{_datadir}/applications/%{name}.desktop
for size in 86x86 108x108 128x128 172x172; do
    install -D -m 644 icons/$size/%{name}.png \
        %{buildroot}%{_datadir}/icons/hicolor/$size/apps/%{name}.png
done
find %{buildroot}%{_datadir} -type f -exec chmod 644 {} +

%files
%defattr(-,root,root,-)
%{_datadir}/%{name}
%{_datadir}/applications/%{name}.desktop
%{_datadir}/icons/hicolor/*/apps/%{name}.png
