const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
function load(file) {
  const context = vm.createContext({});
  vm.runInContext(fs.readFileSync(path.join(__dirname, "..", file), "utf8"), context);
  return context;
}
const model = load("home/desktop/quickshell/todo/TodoModel.js");
const palette = load("home/desktop/quickshell/shared/Palette.js");
const todo = {id: 100, text: "existing", done: false, createdAt: "2026-01-01", extra: "preserve"};
test("todo theme deploys imported scripts beside its QML file", () => {
  const theme = fs.readFileSync(path.join(__dirname, "..", "home/desktop/quickshell/todo/Theme.qml"), "utf8");
  const module = fs.readFileSync(path.join(__dirname, "..", "home/desktop/quickshell/todo/default.nix"), "utf8");
  assert.match(theme, /import "\.\/Palette\.js" as Palette/);
  assert.match(module, /"quickshell\/todo\/Palette\.js"\.source = \.\.\/shared\/Palette\.js;/);
});
test("dynamic island deploys imported scripts inside its configuration root", () => {
  const appearance = fs.readFileSync(path.join(__dirname, "..", "home/desktop/quickshell/dynamic-island/Common/Appearance.qml"), "utf8");
  const module = fs.readFileSync(path.join(__dirname, "..", "home/desktop/quickshell/dynamic-island/default.nix"), "utf8");
  assert.match(appearance, /import "\.\/Palette\.js" as Palette/);
  assert.match(module, /"quickshell\/dynamic-island\/Common\/Palette\.js"\.source = \.\.\/shared\/Palette\.js;/);
});
test("todo reads legacy arrays and object documents", () => {
  assert.equal(model.decode(JSON.stringify([todo]))[0].text, "existing");
  assert.equal(model.decode(JSON.stringify({todos: [todo]}))[0].id, 100);
  assert.equal(model.decode("").length, 0);
});
test("invalid todo data is rejected instead of converted into an empty document", () => {
  for (const raw of ["{", "null", "{}", '{"todos":[null]}', JSON.stringify([todo, todo])])
    assert.throws(() => model.decode(raw));
});
test("two additions in the same millisecond have distinct IDs", () => {
  const first = model.add([], "first", 100);
  const second = model.add(first, " second ", 100);
  assert.notEqual(second[0].id, second[1].id);
  assert.equal(second[1].text, "second");
  assert.equal(model.add(second, " ", 100), second);
});
test("editing changes only the selected text and preserves completion and metadata", () => {
  const completed = {...todo, id: 1770000000000, done: true};
  const todos = [todo, completed];
  const updated = model.edit(todos, completed.id, "  修改内容  ");
  assert.equal(updated[0], todo);
  assert.deepEqual({...updated[1]}, {...completed, text: "修改内容"});
  assert.equal(completed.text, "existing");
  assert.equal(model.edit(todos, todo.id, "  "), todos);
  assert.equal(model.edit(todos, todo.id, " existing "), todos);
  assert.equal(model.edit(todos, 999, "missing"), todos);
});
test("toggling todo does not mutate input or discard extra fields", () => {
  const updated = model.toggle([todo], 100);
  assert.equal(todo.done, false);
  assert.equal(updated[0].done, true);
  assert.equal(updated[0].extra, "preserve");
  assert.equal(model.clearCompleted(updated).length, 0);
  assert.equal(model.remove([todo], 100).length, 0);
});
test("theme parser accepts supported colors and rejects malformed values", () => {
  assert.equal(palette.isColorValue("#abcdef"), true);
  assert.equal(palette.isColorValue("#12345678"), true);
  assert.equal(palette.isColorValue("#xyz123"), false);
  assert.equal(palette.tomlColor('blue = "#123456"\n', "blue"), "#123456");
  assert.equal(palette.tomlColor('blue = "invalid"', "blue"), "");
});
