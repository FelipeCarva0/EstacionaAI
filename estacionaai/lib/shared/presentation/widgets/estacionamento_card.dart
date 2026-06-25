import 'package:estacionaai/shared/models/estacionamento.dart';
import 'package:flutter/material.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';



class EstacionamentoCard extends StatelessWidget {
  final Widget? trailing;
  final Widget? child;
  final Estacionamento estacionamento;

  const EstacionamentoCard({
    super.key,
    this.child,
    this.trailing,
    required this.estacionamento,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(10),
      decoration: BoxDecoration(color: AppColors.background),

      //IMAGEM
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: AppColors.white,
              image: DecorationImage(
                image: NetworkImage(estacionamento.logoEstacionamento), // Substituir pela imagem que vai vim do BD
                fit: BoxFit.cover,
              ),
            ),
          ),
          SizedBox(width: 10),
          Expanded(child: child ?? SizedBox()),
          
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
