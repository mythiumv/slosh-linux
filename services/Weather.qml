pragma Singleton
import QtQuick
import Quickshell
import qs.core

// open-meteo.com needs no key. Nothing is asked until a city is set.
Singleton {
    id: root
    property bool on: false
    property string icon: ""
    property string temp: ""
    property string about: ""
    readonly property string wanted: Config.v.weatherPlace.trim() + "|" + Config.v.weatherUnit

    function get(url, done) {
        const asked = wanted, r = new XMLHttpRequest();
        r.onreadystatechange = () => {
            if (r.readyState !== XMLHttpRequest.DONE || asked !== wanted) return;
            try {
                if (r.status !== 200) throw new Error("status " + r.status);
                done(JSON.parse(r.responseText));
            } catch (e) { about = "Weather failed: " + e.message; retry.restart(); }
        };
        r.open("GET", url);
        r.send();
    }
    function load() {
        const city = Config.v.weatherPlace.trim();
        if (!city) { on = false; return; }
        get("https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(city), g => {
            const p = g.results?.[0];
            if (!p) { on = false; about = "City not found"; return; }
            get("https://api.open-meteo.com/v1/forecast?current=temperature_2m,weather_code,is_day&latitude=" + p.latitude
                + "&longitude=" + p.longitude + "&temperature_unit=" + Config.v.weatherUnit, w => {
                const c = w.current, code = c.weather_code, night = c.is_day ? "" : "-night";
                const kind = code === 0 ? ["weather-clear" + night, "Clear"] : code < 3 ? ["weather-few-clouds" + night, "Some clouds"]
                    : code === 3 ? ["weather-overcast", "Overcast"] : code < 50 ? ["weather-fog", "Fog"]
                    : code < 70 || (code >= 80 && code < 83) ? ["weather-showers", "Rain"]
                    : code < 90 ? ["weather-snow", "Snow"] : ["weather-storm", "Storm"];
                icon = kind[0] + "-symbolic";
                temp = Math.round(c.temperature_2m) + "°";
                about = kind[1] + " in " + p.name;
                on = true;
            });
        });
    }
    onWantedChanged: typing.restart()
    Timer { id: typing; interval: 1200; running: true; onTriggered: root.load() }
    Timer { id: retry; interval: 60000; onTriggered: root.load() }
    Timer { interval: Config.v.weatherEvery * 60000; running: Config.v.weatherPlace !== ""; repeat: true; onTriggered: root.load() }
}
