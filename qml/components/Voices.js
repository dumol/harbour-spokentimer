// The voices to choose from, by the names of their folders in voice/.
.pragma library

var list = [
    { id: "emma", name: "Emma (British)" },
    { id: "john", name: "John (American)" }
]

function indexOf(id) {
    for (var i = 0; i < list.length; i++) {
        if (list[i].id === id) {
            return i
        }
    }
    return 0
}
