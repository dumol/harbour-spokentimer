// The intervals to choose from, in seconds. The shortest one leaves enough time to
// finish speaking.
var common = [5, 10, 15, 20, 30, 60, 120, 300, 600, 900, 1800, 3600]

// With one more if it isn't a common one, as it may have been set in version 1.1.
function choices(extra) {
    if (extra <= 0 || common.indexOf(extra) >= 0) {
        return common
    }
    return common.concat(extra).sort(function(a, b) { return a - b })
}

// Such as "1 min 30 s".
function shorten(time) {
    return [[Math.floor(time / 3600), "h"], [Math.floor(time / 60) % 60, "min"], [time % 60, "s"]]
            .filter(function(part) { return part[0] > 0 })
            .map(function(part) { return part.join(" ") })
            .join(" ")
}

// Such as "2 minutes and 1 second", for a time in seconds.
function describe(time) {
    var parts = _part(Math.floor(time / 3600), "hour")
            .concat(_part(Math.floor(time / 60) % 60, "minute"))
            .concat(_part(Math.floor(time) % 60, "second"))
    var last = parts.pop()
    return parts.length === 0 ? last : parts.join(", ") + " and " + last
}

function _part(number, unit) {
    if (number === 0) {
        return []
    }
    return [number + " " + unit + (number === 1 ? "" : "s")]
}
