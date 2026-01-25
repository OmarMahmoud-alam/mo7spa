import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:mo7spa/core/generated/images.dart';
import 'package:mo7spa/features/in_boarding/domain/model/in_boarding_model.dart';
import '../../../core/data_source/dio_helper.dart';
import '../../../core/utils/Locator.dart';
import 'in_boarding_states.dart';

class InBoardingCubit extends Cubit<InBoardingStates> {
  InBoardingCubit() : super(InBoardingInitial());
  static InBoardingCubit get(context) => BlocProvider.of(context);
  List<InBoardingModel> inBoardingList = [
    InBoardingModel(
      title: 'Welcome to mo7spa',
      description:
          'mo7spa is a new app that will help you to find the best places to visit in Egypt',
      image: ImgMangment.onboarding1,
    ),
    InBoardingModel(
      title: 'Welcome to mo7spa',
      description:
          'mo7spa is a new app that will help you to find the best places to visit in Egypt',
      image: ImgMangment.onboarding2,
    ),
    InBoardingModel(
      title: 'Welcome to mo7spa',
      description:
          'mo7spa is a new app that will help you to find the best places to visit in Egypt',
      image: ImgMangment.onboarding3,
    ),
  ];
}
