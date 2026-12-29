/// Who may see a section.
///
/// [customer] sections are listed for everyone, and show a login prompt when
/// signed out. [owner] sections are never listed for anyone but the owner.
/// This only controls what is displayed: the API enforces access.
enum SectionAccess { public, customer, owner }

enum AppSection {
  home('Home', SectionAccess.public),
  catalogue('Catalogue', SectionAccess.public),
  quoteList('Quote list', SectionAccess.public),
  about('About', SectionAccess.public),
  orders('My orders', SectionAccess.customer),
  assistant('Assistant', SectionAccess.customer),
  quoteInbox('Quote inbox', SectionAccess.owner),
  importDocument('Import', SectionAccess.owner),
  ledger('Ledger', SectionAccess.owner);

  const AppSection(this.label, this.access);

  final String label;
  final SectionAccess access;

  static List<AppSection> visibleTo({required bool isOwner}) =>
      values.where((s) => s.access != SectionAccess.owner || isOwner).toList();
}
