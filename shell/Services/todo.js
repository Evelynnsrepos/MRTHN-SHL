.pragma library
// The to-do list: one plain text file, one task per line, "x " in front of a finished one
// (the todo.txt way), so it can be edited anywhere. Text is shown as plain text only.
var MAX = 200;
function clean(s) { return String(s).replace(/[\0-\x1f\x7f]+/g, " ").trim().slice(0, 200); }
function parse(text) {
    return (text || "").split("\n").map(function (l) {
        var done = /^x\s/i.test(l);
        return { done: done, text: clean(done ? l.slice(2) : l) };
    }).filter(function (t) { return t.text; }).slice(0, MAX);
}
function serialize(list) { return list.map(function (t) { return (t.done ? "x " : "") + t.text + "\n"; }).join(""); }
// a task whose text starts with "x " would read back as finished
function add(list, text) { var t = clean(text).replace(/^x\s+/i, ""); return t ? [{ done: false, text: t }].concat(list).slice(0, MAX) : list; }
function toggle(list, i) { return list.map(function (t, k) { return k === i ? { done: !t.done, text: t.text } : t; }); }
function open(list) { return list.map(function (t, i) { return { i: i, done: t.done, text: t.text }; }).filter(function (t) { return !t.done; }); }
