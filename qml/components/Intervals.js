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
