import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../config/app_theme.dart';
import '../models/servicio_model.dart';

class PromoCarousel extends StatefulWidget {
  final List<Promocion> promociones;
  final void Function(Promocion promo)? onTapPromo;

  const PromoCarousel({
    super.key,
    required this.promociones,
    this.onTapPromo,
  });

  @override
  State<PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends State<PromoCarousel> {
  final PageController _controller = PageController(viewportFraction: 0.91);
  int _currentPage = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.promociones.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.goldPrimary.withValues(alpha: 0.35)),
        ),
        child: const Row(
          children: [
            Icon(Icons.auto_awesome, color: AppTheme.goldPrimary, size: 28),
            SizedBox(width: 14),
            Expanded(
              child: Text(
                'Experiencias de seda y bio-cauterización disponibles en esta sede.',
                style: TextStyle(color: AppTheme.ivoryText, fontSize: 13.5),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 242,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.promociones.length,
            onPageChanged: (idx) => setState(() => _currentPage = idx),
            itemBuilder: (context, index) {
              final promo = widget.promociones[index];
              final refPrice = promo.precioOferta * 1.25;
              final imgUrl = ApiConfig.resolveMediaUrl(promo.imagenUrl);
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: AppTheme.goldPrimary.withValues(alpha: 0.45),
                    width: 1.1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Banner visual superior con foto real de promoción (o gradiente de respaldo)
                    SizedBox(
                      height: 88,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xFF2B2214),
                                  Color(0xFF17161B),
                                  Color(0xFF332613),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                          ),
                          if (imgUrl != null)
                            Image.network(
                              imgUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const SizedBox.shrink(),
                            ),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppTheme.bgCharcoal.withValues(alpha: 0.72),
                                  AppTheme.bgCharcoal.withValues(alpha: 0.25),
                                ],
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                              ),
                            ),
                          ),
                          Positioned(
                            right: -12,
                            bottom: -16,
                            child: Icon(
                              Icons.auto_awesome_rounded,
                              size: 86,
                              color: AppTheme.goldPrimary.withValues(alpha: 0.12),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppTheme.goldPrimary,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.auto_awesome, size: 11, color: AppTheme.bgCharcoal),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            (promo.fechaInicio != null && promo.fechaFin != null)
                                                ? '${promo.fechaInicio} · ${promo.fechaFin}'
                                                : 'Solo esta semana',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppTheme.bgCharcoal,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.bgCharcoal.withValues(alpha: 0.78),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppTheme.goldPrimary.withValues(alpha: 0.35)),
                                  ),
                                  child: const Text(
                                    '25% OFF',
                                    style: TextStyle(
                                      color: AppTheme.goldLight,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              promo.titulo,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.ivoryText,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Expanded(
                              child: Text(
                                promo.descripcion,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.mutedText,
                                  fontSize: 12,
                                  height: 1.3,
                                ),
                              ),
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'S/ ${refPrice.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        color: AppTheme.mutedText,
                                        fontSize: 11.5,
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                    Text(
                                      'S/ ${promo.precioOferta.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        color: AppTheme.goldLight,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        height: 1.05,
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                ElevatedButton(
                                  onPressed: widget.onTapPromo != null
                                      ? () => widget.onTapPromo!(promo)
                                      : null,
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 9,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text('Aprovechar', style: TextStyle(fontSize: 12.5)),
                                      SizedBox(width: 4),
                                      Icon(Icons.arrow_forward_rounded, size: 15),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        if (widget.promociones.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.promociones.length, (i) {
              final active = i == _currentPage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 20 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active ? AppTheme.goldPrimary : AppTheme.borderSubtle,
                  borderRadius: BorderRadius.circular(10),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}
