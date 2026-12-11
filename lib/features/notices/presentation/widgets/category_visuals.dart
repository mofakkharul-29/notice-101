import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

/// Maps fixture category ids to a Material icon and translation key.
/// Unknown ids fall back to a neutral icon and the provided category text
/// (data, not an error) so nothing is hidden or invented.
class CategoryVisual {
  const CategoryVisual(this.icon, this.translationKey);

  final IconData icon;
  final String? translationKey;

  static const _byId = <String, CategoryVisual>{
    'academic': CategoryVisual(Icons.school_outlined, 'category.academic'),
    'academics': CategoryVisual(Icons.school_outlined, 'category.academic'),
    'class': CategoryVisual(Icons.class_outlined, 'category.classes'),
    'classes': CategoryVisual(Icons.class_outlined, 'category.classes'),
    'exam': CategoryVisual(Icons.edit_note_outlined, 'category.exam'),
    'exams': CategoryVisual(Icons.edit_note_outlined, 'category.exam'),
    'examination': CategoryVisual(Icons.edit_note_outlined, 'category.exam'),
    'event': CategoryVisual(Icons.event_outlined, 'category.event'),
    'events': CategoryVisual(Icons.event_outlined, 'category.event'),
    'library': CategoryVisual(Icons.local_library_outlined, 'category.library'),
    'fees': CategoryVisual(Icons.payments_outlined, 'category.fees'),
    'fee': CategoryVisual(Icons.payments_outlined, 'category.fees'),
    'finance': CategoryVisual(Icons.payments_outlined, 'category.fees'),
    'sports': CategoryVisual(Icons.sports_soccer_outlined, 'category.sports'),
    'sport': CategoryVisual(Icons.sports_soccer_outlined, 'category.sports'),
    'holiday': CategoryVisual(Icons.beach_access_outlined, 'category.holiday'),
    'holidays': CategoryVisual(Icons.beach_access_outlined, 'category.holiday'),
    'administration': CategoryVisual(
      Icons.apartment_outlined,
      'category.administration',
    ),
    'admin': CategoryVisual(
      Icons.apartment_outlined,
      'category.administration',
    ),
    'scholarship': CategoryVisual(
      Icons.workspace_premium_outlined,
      'category.scholarship',
    ),
    'health': CategoryVisual(
      Icons.health_and_safety_outlined,
      'category.health',
    ),
    'transport': CategoryVisual(
      Icons.directions_bus_outlined,
      'category.transport',
    ),
    'club': CategoryVisual(Icons.groups_outlined, 'category.club'),
    'clubs': CategoryVisual(Icons.groups_outlined, 'category.club'),
    'general': CategoryVisual(Icons.campaign_outlined, 'category.general'),
  };

  static CategoryVisual of(String category) =>
      _byId[category.trim().toLowerCase()] ??
      const CategoryVisual(Icons.campaign_outlined, null);

  String label(BuildContext context, String category) {
    final key = translationKey;
    return key == null ? category : context.tr(key);
  }
}
