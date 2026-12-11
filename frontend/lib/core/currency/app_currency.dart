/// The signed-in user's home currency (ISO code), for amounts that belong
/// to the user rather than to a group: personal spending, budgets,
/// accounts, totals. Kept in step with the profile by the auth provider;
/// "INR" before sign-in. [CurrencyFormatter] uses it when no currency is
/// given.
abstract final class AppCurrency {
  static String home = 'INR';
}
