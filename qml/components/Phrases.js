// What to say, as the names of the recordings in voice/ separated by spaces.
// Times are in seconds.
.pragma library

function announcement(elapsed, duration, sayLeft) {
    if (elapsed >= duration) {
        return (sayLeft ? "" : time(duration) + " ") + "time-is-up"
    }
    return sayLeft ? time(duration - elapsed) + " left" : time(elapsed)
}

// For example "1 hour 40 5 minutes".
function time(seconds) {
    return _count(Math.floor(seconds / 3600), "hour")
            .concat(_count(Math.floor(seconds / 60) % 60, "minute"))
            .concat(_count(Math.floor(seconds) % 60, "second"))
            .join(" ")
}

// For example "40", "5", "minutes".
function _count(number, unit) {
    if (number === 0) {
        return []
    }
    var words = []
    if (number < 20) {
        words.push(String(number))
    } else {
        words.push(String(number - number % 10))
        if (number % 10 > 0) {
            words.push(String(number % 10))
        }
    }
    words.push(number === 1 ? unit : unit + "s")
    return words
}
