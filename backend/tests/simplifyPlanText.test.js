import { test } from 'node:test';
import assert from 'node:assert/strict';
import { planSentence } from '../src/utils/simplifyPlanText.js';

const p = (name, amount) => ({ name, amount });

test('one person to pay', () => {
  assert.equal(planSentence([p('Max', '€25.00')], []), 'You now pay Max €25.00.');
});

test('two to pay, one paying you', () => {
  assert.equal(
    planSentence([p('Noah', '€20.00'), p('Emma', '€5.00')], [p('Lukas', '€5.00')]),
    'You now pay Noah €20.00 and Emma €5.00. Lukas now pays you €5.00.',
  );
});

test('many people: two named, the rest counted', () => {
  assert.equal(
    planSentence([], [p('A', '€3'), p('B', '€2'), p('C', '€1'), p('D', '€1')]),
    'A €3, B €2 and 2 more now pay you.',
  );
});

test('nothing open', () => {
  assert.equal(planSentence([], []), "You're settled up.");
});
