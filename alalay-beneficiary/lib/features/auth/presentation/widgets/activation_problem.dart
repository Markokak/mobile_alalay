import '../../../../core/network/api_exception.dart';
import '../../../../l10n/l10n.dart';
import '../../../profile/domain/card_type.dart';

/// Why a card cannot be activated, in words.
typedef ActivationProblem = ({String title, String? message});

/// The server checks the card twice: when it is scanned and when the PIN is
/// set. Both answers are explained here. [idNumber] tells which office to
/// contact.
ActivationProblem activationProblem(
  AppLocalizations l10n,
  ApiException error,
  String idNumber,
) {
  final office = l10n.office(
    idNumber.startsWith('PWD') ? CardType.pwd : CardType.sc,
  );
  return switch (error.code) {
    'CARD_NOT_REGISTERED' => (
      title: l10n.activateNotRegisteredTitle,
      message: l10n.activateNotRegisteredBody(office),
    ),
    'CARD_INACTIVE' => (
      title: l10n.cardInactiveTitle,
      message: l10n.activateCardBody(office),
    ),
    'CARD_REVOKED' => (
      title: l10n.cardRevokedTitle,
      message: l10n.activateCardBody(office),
    ),
    ApiException.accountDeactivated => (
      title: l10n.accountDeactivatedTitle,
      message: l10n.accountDeactivatedBody,
    ),
    _ => (title: l10n.apiError(error), message: null),
  };
}
