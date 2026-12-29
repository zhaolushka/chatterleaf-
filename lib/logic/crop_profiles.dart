import '../data/models.dart';

/// Crop profile (Agro-intelligence track): preset thresholds and facts for class.
class CropProfile {
  final String key;
  final String title; // "Tomatoes"
  final String noun; // "tomato"
  final String idealTemp; // "20–28 °C"
  final GreenhouseSettings preset;
  final String tempFact;
  final String funFact;

  const CropProfile({
    required this.key,
    required this.title,
    required this.noun,
    required this.idealTemp,
    required this.preset,
    required this.tempFact,
    required this.funFact,
  });
}

const cropProfiles = <String, CropProfile>{
  'monstera': CropProfile(
    key: 'monstera',
    title: 'Monstera',
    noun: 'monstera',
    idealTemp: '18–27 °C',
    preset: GreenhouseSettings(tempMin: 16, tempMax: 30, humidityMin: 50, humidityMax: 75, soilMin: 35),
    tempFact: 'Monstera comes from tropical forests: it likes warmth, but strong heat dries its leaves.',
    funFact: 'My leaves have holes in them, and young leaves are still whole.',
  ),
  'calathea': CropProfile(
    key: 'calathea',
    title: 'Calathea',
    noun: 'calathea',
    idealTemp: '18–27 °C',
    preset: GreenhouseSettings(tempMin: 18, tempMax: 32, humidityMin: 60, humidityMax: 92, soilMin: 40),
    tempFact: 'Calathea loves warm, humid air. In dry air the edges of its leaves turn brown.',
    funFact: 'I lift my leaves in the evening and lower them in the morning.',
  ),
  'basil': CropProfile(
    key: 'basil',
    title: 'Basil',
    noun: 'basil',
    idealTemp: '18–27 °C',
    preset: GreenhouseSettings(tempMin: 12, tempMax: 27, humidityMin: 50, humidityMax: 80, soilMin: 30),
    tempFact: 'Basil is afraid of cold: near 5 °C its leaves turn dark.',
    funFact: 'Basil is a relative of mint.',
  ),
  'tomato': CropProfile(
    key: 'tomato',
    title: 'Tomatoes',
    noun: 'tomato',
    idealTemp: '20–28 °C',
    preset: GreenhouseSettings(tempMin: 16, tempMax: 30, humidityMin: 50, humidityMax: 75, soilMin: 35),
    tempFact: 'Above 30 °C tomato pollen stops working, so no fruit can grow.',
    funFact: 'Tomatoes come from South America, and Europeans once thought they were poisonous!',
  ),
  'cucumber': CropProfile(
    key: 'cucumber',
    title: 'Cucumbers',
    noun: 'cucumber',
    idealTemp: '22–30 °C',
    preset: GreenhouseSettings(tempMin: 18, tempMax: 32, humidityMin: 70, humidityMax: 92, soilMin: 40),
    tempFact: 'Cucumbers love warmth and water: below 15 °C they simply stop growing.',
    funFact: 'A cucumber is about 95 % water.',
  ),
  'strawberry': CropProfile(
    key: 'strawberry',
    title: 'Strawberries',
    noun: 'strawberry',
    idealTemp: '18–25 °C',
    preset: GreenhouseSettings(tempMin: 12, tempMax: 27, humidityMin: 60, humidityMax: 80, soilMin: 30),
    tempFact: 'In the heat strawberries flower less and the berries stay small.',
    funFact: 'Strawberry seeds are on the outside — about 200 on one berry.',
  ),
  'greens': CropProfile(
    key: 'greens',
    title: 'Herbs',
    noun: 'dill',
    idealTemp: '15–22 °C',
    preset: GreenhouseSettings(tempMin: 10, tempMax: 25, humidityMin: 55, humidityMax: 85, soilMin: 35),
    tempFact: 'Dill and parsley like it cool: in the heat they rush to flower.',
    funFact: 'People grew dill in Ancient Egypt — as medicine.',
  ),
};

/// Profiles offered in bed settings (the plants from the design).
const mainProfiles = ['monstera', 'calathea', 'basil'];

CropProfile profileFor(String cropKey) => cropProfiles[cropKey] ?? cropProfiles['greens']!;
