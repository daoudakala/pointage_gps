import 'package:flutter/material.dart';

class CarteNiveau extends StatelessWidget {
  const CarteNiveau({
    super.key,
    required this.icon,
    required this.iconeCouleur,
    required this.nom,
    required this.valeur,
    required this.valeurCouleur,
    required this.onTap,
  });

  final IconData icon;
  final MaterialColor iconeCouleur;
  final String nom;
  final int valeur;
  final MaterialColor valeurCouleur;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: iconeCouleur.shade50,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, size: 22, color: iconeCouleur.shade700),
                  Icon(Icons.chevron_right, size: 18, color: iconeCouleur.shade400),
                ],
              ),
              const SizedBox(height: 8),
              Text('$valeur',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: valeurCouleur.shade900)),
              const SizedBox(height: 2),
              Text(
                nom,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: iconeCouleur.shade900),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}