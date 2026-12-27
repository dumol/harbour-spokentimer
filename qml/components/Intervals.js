// Such as "2 minutes and one second".
function full(time) {
    var parts = _part(Math.floor(time / 3600), "hour")
            .concat(_part(Math.floor(time / 60) % 60, "minute"))
            .concat(_part(Math.floor(time) % 60, "second"))
    var last = parts.pop()
    return parts.length === 0 ? last : parts.join(", ") + " and " + last
}

// What follows "every" for a time in seconds, such as "2 minutes and 3 seconds".
// One of the largest unit goes without a number: "minute and one second".
function describe(time) {
    return full(time).replace(/^one /, "")
}

function _part(number, unit) {
    if (number === 0) {
        return []
    }
    return [number === 1 ? "one " + unit : number + " " + unit + "s"]
}
