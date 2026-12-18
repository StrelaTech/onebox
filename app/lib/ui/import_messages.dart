import '../l10n/strings.dart';
import '../models.dart';

String importReasonText(String reason, OneBoxStrings s) {
  switch (reason) {
    case 'insecure_url':
    case 'INSECURE_URL':
      return s.errorInsecureConnection;
    case 'invalid_url':
    case 'INVALID_URL':
      return s.errorInvalidUrl;
    case 'network':
    case 'NETWORK':
      return s.errorNetwork;
    case 'empty_content':
    case 'EMPTY_CONTENT':
      return s.errorNoServersInSubscription;
    case 'no_new_servers':
    case 'NO_NEW_SERVERS':
      return s.noNewServers;
    default:
      return s.unrecognizedInput;
  }
}

String importResultMessage(ImportResult result, OneBoxStrings s) {
  if (result.ok) {
    final sub = result.subscription;
    if (sub != null && sub.isServersProfile) {
      return s.addedServers(result.serversAdded);
    }
    final title = sub?.title ?? '';
    if (result.created) return s.subscriptionAdded(title, result.serversCount);
    return s.subscriptionUpdated(title, result.serversCount);
  }
  return importReasonText(result.reason, s);
}
