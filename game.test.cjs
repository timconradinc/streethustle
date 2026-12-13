const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const Game = vm.runInNewContext(fs.readFileSync(__dirname + "/game.js", "utf8") + "\nGame");

test("daily interest rounds debt up and savings down", () => {
  const g = new Game();
  g.deposit(1999);
  assert.ok(g.jet(1));
  assert.equal(g.debt, 6050);
  assert.equal(g.bank, 2098);
  g.newGame();
  g.repay(1);
  g.jet(1);
  assert.equal(g.debt, 6049);
});

test("partial stash transfers preserve purchase costs", () => {
  const g = new Game();
  g.prices[0] = 500;
  g.buy(0, 3);
  g.stashPut(0, 3);
  g.stashTake(0, 1);
  assert.equal(g.avgPaid(0), 500);
  g.prices[0] = 300;
  g.buy(0, 1);
  g.stashTake(0, 2);
  assert.equal(g.avgPaid(0), 450);
  assert.equal(g.paid[0], 1800);
});

test("last day counts cash plus savings minus debt, and restart clears the score", () => {
  const g = new Game();
  g.newGame(42);
  g.deposit(1000);
  for (let day = 1; day < 30; day++) {
    assert.ok(g.jet(1 - g.loc));
    while (g.pending.length) g.decline();
    assert.equal(g.day, day + 1);
    assert.equal(g.gameOver, false);
  }
  assert.ok(g.jet(0));
  assert.equal(g.gameOver, true);
  assert.equal(g.finalScore, g.cash + g.bank - g.debt);
  g.newGame();
  assert.equal(g.day, 1);
  assert.equal(g.finalScore, 0);
});
