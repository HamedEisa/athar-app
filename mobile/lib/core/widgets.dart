import 'package:flutter/material.dart';
import 'api.dart';
import 'strings.dart';
import '../features/items/item_detail.dart';

/// فلتر بسيط بين تبويب الرئيسية وتبويب استكشف
final exploreFilter = ValueNotifier<Map<String, String>>({});
/// تبويب نشاطي: 0 طلباتي، 1 إشعارات، 2 إعلاناتي
final activityTab = ValueNotifier<int>(0);

class AtharLogo extends StatelessWidget {
  final double size; const AtharLogo({super.key, this.size = 64});
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [Color(0xFF2E7D5B), Color(0xFF66BB6A)], begin: Alignment.topRight, end: Alignment.bottomLeft)),
    child: Icon(Icons.volunteer_activism, color: Colors.white, size: size * 0.55));
}

class FreeBadge extends StatelessWidget {
  const FreeBadge({super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(12)),
    child: const Text(freeLabel, style: TextStyle(color: Color(0xFF2E7D5B), fontWeight: FontWeight.bold, fontSize: 12)));
}

class ItemCard extends StatelessWidget {
  final Map item; const ItemCard({super.key, required this.item});
  @override
  Widget build(BuildContext context) {
    final photos = (item['photos'] as List?) ?? [];
    return Card(clipBehavior: Clip.antiAlias, child: InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ItemDetail(item: item))),
      child: Padding(padding: const EdgeInsets.all(8), child: Row(children: [
        ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 84, height: 84,
          child: photos.isEmpty
            ? Container(color: const Color(0xFFE8F5E9), child: const Icon(Icons.card_giftcard, size: 36, color: Color(0xFF2E7D5B)))
            : Image.network(Api.photoUrl(photos[0] as String), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image)))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${item['title']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 2),
          Text('${conditions[item['condition']] ?? ''} • ${item['area'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 6),
          const FreeBadge(),
        ])),
        const Icon(Icons.chevron_left),
      ]))));
  }
}
