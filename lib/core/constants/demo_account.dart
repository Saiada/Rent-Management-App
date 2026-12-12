/// Email of the single pre-populated demo account.
/// Any other email starts as a clean user with empty leases, payments, and reviews.
const String kDemoAccountEmail = 'demo@rentley.app';

bool isDemoAccount(String? email) =>
    email?.trim().toLowerCase() == kDemoAccountEmail;
