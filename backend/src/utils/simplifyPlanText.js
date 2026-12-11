/**
 * One member's part of a group's payment plan, as a sentence for the
 * "Simplify debts turned on/off" notification:
 *   "You now pay Max €25.00."
 *   "You now pay Noah €20.00 and Emma €5.00."
 *   "Lukas now pays you €5.00."
 *   "You're settled up."
 *
 * @param {Array<{name: string, amount: string}>} pay  people you pay
 * @param {Array<{name: string, amount: string}>} get  people who pay you
 *   amounts already formatted ("€25.00"), largest first.
 */
export function planSentence(pay, get) {
  const parts = [];
  if (pay.length) parts.push(`You now pay ${list(pay)}.`);
  if (get.length) {
    parts.push(
      get.length === 1
        ? `${get[0].name} now pays you ${get[0].amount}.`
        : `${list(get)} now pay you.`,
    );
  }
  return parts.length ? parts.join(' ') : "You're settled up.";
}

/** "Max €25.00", "Noah €20.00 and Emma €5.00", "A €1, B €2 and 3 more". */
function list(people) {
  const shown = people.slice(0, 2).map((p) => `${p.name} ${p.amount}`);
  const more = people.length - shown.length;
  if (more > 0) return `${shown.join(', ')} and ${more} more`;
  return shown.join(' and ');
}
