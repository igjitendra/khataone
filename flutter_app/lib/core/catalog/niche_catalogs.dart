import 'package:flutter/material.dart';

class BusinessNicheInfo {
  final String id;
  final String labelEn;
  final String labelHi;
  final IconData icon;

  const BusinessNicheInfo({
    required this.id,
    required this.labelEn,
    required this.labelHi,
    required this.icon,
  });

  String label(bool isHi) => isHi ? labelHi : labelEn;
}

class CatalogTemplateItem {
  final String name;
  final String category;
  final String unit;
  final String hsnCode;
  final double taxRate;
  final bool trackExpiry;

  const CatalogTemplateItem({
    required this.name,
    required this.category,
    required this.unit,
    required this.hsnCode,
    required this.taxRate,
    this.trackExpiry = false,
  });
}

class CatalogTemplateCategory {
  final String name;
  final List<CatalogTemplateItem> items;

  const CatalogTemplateCategory({required this.name, required this.items});
}

const List<BusinessNicheInfo> businessNiches = [
  BusinessNicheInfo(
    id: 'grocery',
    labelEn: 'Grocery',
    labelHi: 'किराना (Grocery)',
    icon: Icons.shopping_basket_outlined,
  ),
  BusinessNicheInfo(
    id: 'pharmacy',
    labelEn: 'Pharmacy',
    labelHi: 'दवाखाना (Pharmacy)',
    icon: Icons.medication_outlined,
  ),
  BusinessNicheInfo(
    id: 'cafe',
    labelEn: 'Café',
    labelHi: 'कैफे / रेस्टोरेंट',
    icon: Icons.restaurant_outlined,
  ),
  BusinessNicheInfo(
    id: 'bakery',
    labelEn: 'Bakery',
    labelHi: 'बेकरी (Bakery)',
    icon: Icons.cake_outlined,
  ),
  BusinessNicheInfo(
    id: 'fruits_veg',
    labelEn: 'Fruits & veg',
    labelHi: 'फल व सब्ज़ी',
    icon: Icons.eco_outlined,
  ),
  BusinessNicheInfo(
    id: 'clothing',
    labelEn: 'Clothing',
    labelHi: 'कपड़े (Clothing)',
    icon: Icons.checkroom_outlined,
  ),
  BusinessNicheInfo(
    id: 'footwear',
    labelEn: 'Footwear',
    labelHi: 'जूते-चप्पल (Footwear)',
    icon: Icons.hiking_outlined,
  ),
  BusinessNicheInfo(
    id: 'jewellery',
    labelEn: 'Jewellery',
    labelHi: 'ज्वेलरी (Jewellery)',
    icon: Icons.diamond_outlined,
  ),
  BusinessNicheInfo(
    id: 'cosmetics',
    labelEn: 'Cosmetics',
    labelHi: 'कॉस्मेटिक्स (Beauty)',
    icon: Icons.palette_outlined,
  ),
  BusinessNicheInfo(
    id: 'mobiles',
    labelEn: 'Mobiles',
    labelHi: 'मोबाइल व एक्सेसरीज़',
    icon: Icons.smartphone_outlined,
  ),
  BusinessNicheInfo(
    id: 'electronics',
    labelEn: 'Electronics',
    labelHi: 'इलेक्ट्रॉनिक्स',
    icon: Icons.tv_outlined,
  ),
  BusinessNicheInfo(
    id: 'hardware',
    labelEn: 'Hardware',
    labelHi: 'हार्डवेयर व पेंट',
    icon: Icons.handyman_outlined,
  ),
  BusinessNicheInfo(
    id: 'stationery',
    labelEn: 'Stationery',
    labelHi: 'स्टेशनरी व किताबें',
    icon: Icons.edit_note_outlined,
  ),
  BusinessNicheInfo(
    id: 'toys',
    labelEn: 'Toys',
    labelHi: 'खिलौने (Toys)',
    icon: Icons.toys_outlined,
  ),
  BusinessNicheInfo(
    id: 'optical',
    labelEn: 'Optical',
    labelHi: 'चश्मा (Optical)',
    icon: Icons.visibility_outlined,
  ),
  BusinessNicheInfo(
    id: 'sweets',
    labelEn: 'Sweets',
    labelHi: 'मिठाई व नमकीन',
    icon: Icons.cookie_outlined,
  ),
  BusinessNicheInfo(
    id: 'dairy',
    labelEn: 'Dairy',
    labelHi: 'डेयरी व दूध',
    icon: Icons.local_drink_outlined,
  ),
  BusinessNicheInfo(
    id: 'salon',
    labelEn: 'Salon',
    labelHi: 'सैलून व ब्यूटी',
    icon: Icons.content_cut_outlined,
  ),
  BusinessNicheInfo(
    id: 'services',
    labelEn: 'Services',
    labelHi: 'सेवाएँ (Services)',
    icon: Icons.build_outlined,
  ),
  BusinessNicheInfo(
    id: 'xerox_print',
    labelEn: 'Xerox & print',
    labelHi: 'ज़ेरॉक्स व प्रिंट',
    icon: Icons.print_outlined,
  ),
  BusinessNicheInfo(
    id: 'building',
    labelEn: 'Building',
    labelHi: 'बिल्डिंग मटेरियल',
    icon: Icons.domain_outlined,
  ),
  BusinessNicheInfo(
    id: 'auto_parts',
    labelEn: 'Auto parts',
    labelHi: 'ऑटो पार्ट्स',
    icon: Icons.directions_car_outlined,
  ),
  BusinessNicheInfo(
    id: 'other',
    labelEn: 'Other',
    labelHi: 'अन्य (Other)',
    icon: Icons.storefront_outlined,
  ),
];

BusinessNicheInfo findBusinessNiche(String id) {
  return businessNiches.firstWhere(
    (n) => n.id == id,
    orElse: () => businessNiches.first,
  );
}

String _expandUnit(String raw) {
  switch (raw.trim().toLowerCase()) {
    case 'p':
    case '':
      return 'pcs';
    case 'k':
      return 'kg';
    case 'pk':
      return 'pack';
    case 'dz':
      return 'doz';
    case 'l':
      return 'ltr';
    case 'pr':
      return 'pair';
    case 'st':
      return 'strip';
    case 'bx':
      return 'box';
    case 'g':
      return 'gm';
    case 'mt':
      return 'mtr';
    case 'bt':
      return 'btl';
    case 't':
      return 'ton';
    default:
      return raw.trim();
  }
}

List<CatalogTemplateCategory> getCatalogCategoriesForNiche(String nicheId) {
  final raw = _nichePacks[nicheId] ?? _nichePacks['other']!;
  final categories = <CatalogTemplateCategory>[];
  String currentCat = 'General';
  String defUnit = 'pcs';
  String defHsn = '';
  double defTax = 0;
  var currentItems = <CatalogTemplateItem>[];
  final expiryDefault =
      nicheId == 'pharmacy' || nicheId == 'dairy' || nicheId == 'bakery';

  void flush() {
    if (currentItems.isNotEmpty) {
      categories.add(
        CatalogTemplateCategory(
          name: currentCat,
          items: List.unmodifiable(currentItems),
        ),
      );
      currentItems = <CatalogTemplateItem>[];
    }
  }

  for (final line in raw.split('\n')) {
    final t = line.trim();
    if (t.isEmpty) continue;
    if (t.startsWith('#')) {
      flush();
      final parts = t.substring(1).split('|');
      currentCat = parts[0].trim();
      defUnit = _expandUnit(parts.length > 1 ? parts[1] : 'p');
      defHsn = parts.length > 2 ? parts[2].trim() : '';
      defTax = parts.length > 3
          ? (double.tryParse(parts[3].trim()) ?? 0.0)
          : 0.0;
    } else {
      final parts = t.split('|');
      final name = parts[0].trim();
      if (name.isEmpty) continue;
      final unit = parts.length > 1 && parts[1].trim().isNotEmpty
          ? _expandUnit(parts[1])
          : defUnit;
      final hsn = parts.length > 2 && parts[2].trim().isNotEmpty
          ? parts[2].trim()
          : defHsn;
      final tax = parts.length > 3 && parts[3].trim().isNotEmpty
          ? (double.tryParse(parts[3].trim()) ?? defTax)
          : defTax;
      currentItems.add(
        CatalogTemplateItem(
          name: name,
          category: currentCat,
          unit: unit,
          hsnCode: hsn,
          taxRate: tax,
          trackExpiry: expiryDefault,
        ),
      );
    }
  }
  flush();
  return categories;
}

const Map<String, String> _nichePacks = {
  'grocery': '''
#Rice & grains|k|1006|0
Basmati rice
Sona masoori rice
Ponni rice
Idli rice
Brown rice
Poha (flattened rice)||1904|5
Wheat||1001
Jowar||1007
Bajra||1008
Ragi||1008
Maize||1005
Sooji (rava)||1103
Broken wheat (dalia)||1104
Sabudana||1903|5
#Flour|k|1101|0
Wheat atta
Multigrain atta||1102
Maida
Besan (gram flour)||1106
Rice flour||1102
Ragi flour||1102
Corn flour||1102
Packed atta 5 kg|pk|1101|5
#Dals & pulses|k|0713|0
Toor dal
Moong dal
Urad dal
Chana dal
Masoor dal
Rajma
Kabuli chana
Kala chana
Green moong
Lobia
Matar (dried peas)
Packed toor dal 1 kg|pk|0713|5
#Sugar, salt & jaggery|k|1701|5
Sugar
Brown sugar
Jaggery||1701|0
Mishri
Salt||2501|0
Rock salt||2501|0
Black salt||2501|0
#Edible oil & ghee|l|1508|5
Groundnut oil
Sunflower oil||1512
Mustard oil||1514
Refined soybean oil||1507
Rice bran oil||1515
Coconut oil||1513
Sesame (gingelly) oil||1515
Palm oil||1511
Vanaspati|k|1516
Ghee|l|0405
Cow ghee|l|0405
#Spices & masala|g|0910|5
Turmeric powder
Chilli powder||0904
Coriander powder||0909
Cumin (jeera)||0909
Mustard seeds||1207
Fenugreek (methi)
Black pepper||0904
Cardamom||0908
Cloves||0907
Cinnamon||0906
Bay leaf
Fennel (saunf)||0909
Asafoetida (hing)||1301
Garam masala
Sambar powder
Rasam powder
Chicken masala
Biryani masala
Pav bhaji masala
Chaat masala
Kitchen king masala
Tamarind|k|0813
Dry red chilli|k|0904
#Dry fruits & nuts|g|0801|5
Cashew
Almonds||0802
Raisins||0806
Pistachio||0802
Walnuts||0802
Dates||0804
Dry fig (anjeer)||0804
Groundnut|k|1202
Makhana||0812
Mixed dry fruits|pk
#Tea & coffee|pk|0902|5
Tea powder
Green tea
Tea bags
Filter coffee powder||0901
Instant coffee||2101
Health drink powder||1901
#Biscuits & snacks|pk|1905|5
Glucose biscuits
Cream biscuits
Marie biscuits
Salted crackers
Cookies
Rusk
Wafers
Namkeen||2106
Bhujia sev||2106
Mixture||2106
Potato chips||2005
Banana chips||2008
Peanut chikki||1704
Popcorn||1904
Khakhra||1905|0
Papad||1905|0
#Breakfast & ready to cook|pk|1904|5
Cornflakes
Oats||1104
Muesli
Instant noodles||1902
Pasta||1902
Vermicelli||1902
Idli/dosa batter|k|2106
Ready mix (gulab jamun)||1901
Soup packet||2104
Bread||1905|0
Pav||1905|0
#Sauces, spreads & pickles|p|2103|5
Tomato ketchup
Chilli sauce
Soy sauce
Mayonnaise
Vinegar||2209
Mixed fruit jam||2007
Honey||0409
Peanut butter||2008
Mango pickle||2001
Lime pickle||2001
#Dairy & eggs|p|0401|0
Milk 500 ml|pk
Toned milk 1 L|pk
UHT milk|pk
Curd||0403|5
Paneer|g|0406
Butter||0405|5
Cheese slices||0406|5
Eggs||0407
#Beverages|p|2202|40
Soft drink 750 ml
Soft drink can
Soda||2201|18
Packaged drinking water 1 L||2201|5
Fruit juice 1 L||2009|5
Mango drink||2202|40
Energy drink||2202|40
Rose syrup||2106|5
#Chocolates & sweets|p|1806|5
Chocolate bar
Dairy milk chocolate
Toffees||1704
Lollipop||1704
Chewing gum||1704
Ice cream cup||2105
Ice cream family pack||2105
#Personal care|p|3401|5
Bath soap
Shampoo sachet||3305
Shampoo bottle||3305
Hair oil||3305
Toothpaste||3306
Toothbrush||9603
Shaving cream||3307
Razor blade||8212|18
Face wash||3304|18
Talcum powder||3304|18
Deodorant||3307|18
Cold cream||3304|18
Sanitary pads||9619|0
Baby diapers||9619
Cotton buds||5601
#Household & cleaning|p|3402|18
Detergent powder
Detergent bar||3401
Liquid detergent
Dishwash bar||3402
Dishwash liquid
Floor cleaner||3808
Toilet cleaner||3808
Phenyl||3808
Bleach||2828
Glass cleaner
Mosquito coil||3808
Mosquito repellent liquid||3808
Room freshener||3307
Agarbatti||3307|5
Camphor||2914|5
Matchbox||3605|5
Candles||3406|5
Scrubber||6805
Broom||9603|0
Garbage bags||3923
Aluminium foil||7607
Tissue paper||4818
Batteries AA||8506
#Pooja items|p|3307|5
Dhoop sticks
Cotton wicks||5601
Kumkum||3304|0
Sandalwood paste||3301
Pooja oil|l|1515
''',
  'pharmacy': '''
#Tablets & capsules|st|3004|5
Paracetamol 500 mg tablets
Paracetamol 650 mg tablets
Ibuprofen 400 mg tablets
Cetirizine 10 mg tablets
Levocetirizine tablets
Amoxicillin 500 mg capsules
Azithromycin 500 mg tablets
Pantoprazole 40 mg tablets
Omeprazole 20 mg capsules
Ranitidine tablets
Metformin 500 mg tablets
Glimepiride tablets
Amlodipine 5 mg tablets
Telmisartan 40 mg tablets
Atorvastatin 10 mg tablets
Aspirin 75 mg tablets
Vitamin C tablets
Vitamin B-complex tablets
Calcium + vitamin D3 tablets
Iron + folic acid tablets
Multivitamin capsules
Diclofenac tablets
Domperidone tablets
Ondansetron tablets
Loperamide capsules
Montelukast tablets
Thyroxine tablets
#Syrups & liquids|p|3004|5
Cough syrup
Paracetamol syrup (kids)
Antacid syrup
Multivitamin syrup
Iron tonic
Lactulose solution
Gripe water
Electrolyte drink||2202
ORS sachet||3004
#Drops, creams & sprays|p|3004|5
Eye drops
Ear drops
Nasal drops
Antiseptic cream
Antifungal cream
Pain relief gel
Pain relief spray
Burn cream
Antiseptic liquid||3808|18
Calamine lotion
Vapour rub
Balm
Petroleum jelly||2712|18
Glycerine||2905|18
Medicated powder
#First aid|p|3005|5
Adhesive bandage strips|bx
Crepe bandage
Gauze roll
Cotton roll|pk
Surgical tape
Elastic adhesive bandage
Hand sanitizer||3808|18
Surgical gloves|pr|4015
Face mask||6307
N95 mask||6307
#Devices|p|9018|5
Digital thermometer||9025
BP monitor
Glucometer||9027
Glucometer strips|bx|3822
Pulse oximeter
Nebulizer
Steam inhaler||8516|18
Hot water bag||4014
Weighing scale||8423|18
Syringe 2 ml
Syringe 5 ml
Insulin syringe
Lancets|bx
Walking stick||6602
Knee support||6212
Lumbar belt||6212
Cervical collar
Reading glasses||9004
#Mother & baby|p|1901|5
Infant formula
Baby cereal
Baby diapers|pk|9619
Baby wipes||3307|18
Baby oil||3304|18
Baby soap||3401
Baby powder||3304|18
Feeding bottle||3924
#Nutrition & wellness|p|2106|5
Protein powder
Chyawanprash||3004
Ashwagandha tablets||3004
Glucose powder||1702
Fibre supplement||3004
Digestive tablets||3004
Herbal juice||2202
#Personal & women's care|p|9619|0
Sanitary pads
Panty liners
Menstrual cup||3926|18
Condoms||4014
Pregnancy test kit||3822|5
Adult diapers|pk|9619|5
Sunscreen||3304|18
Moisturiser||3304|18
Lip balm||3304|18
Medicated shampoo||3305|5
Medicated soap||3401|5
Mouthwash||3306|18
Toothpaste (sensitive)||3306|5
Cotton swabs||5601|5
''',
  'cafe': '''
#Beverages|p|996331|5
Tea
Masala tea
Ginger tea
Coffee
Filter coffee
Cold coffee
Badam milk
Lassi
Buttermilk
Fresh lime soda
Fresh juice
Milkshake
Mineral water
#Breakfast|p|996331|5
Idli
Vada
Plain dosa
Masala dosa
Onion uttapam
Rava dosa
Pongal
Upma
Poori
Aloo paratha
Poha
Bread omelette
Chole bhature
#Meals|p|996331|5
Veg thali
Mini meals
Full meals
Curd rice
Lemon rice
Sambar rice
Veg biryani
Chicken biryani
Mutton biryani
Egg biryani
Jeera rice
Fried rice
Dal tadka
Paneer butter masala
Chicken curry
Fish curry
Roti
Butter naan
Chapati
Parotta
#Snacks & chaat|p|996331|5
Samosa
Pakoda
Bajji
Pani puri
Bhel puri
Pav bhaji
Vada pav
Cutlet
French fries
Veg sandwich
Grilled sandwich
Veg burger
Chicken burger
Veg pizza
Momos
Spring roll
Noodles
Gobi manchurian
Chilli chicken
Chicken 65
Shawarma
#Desserts|p|996331|5
Gulab jamun
Ice cream scoop
Fruit salad
Kulfi
Falooda
Brownie with ice cream
Payasam
#Parcel & extras|p|996331|5
Parcel charge
Extra chutney
Extra sambar
Raita
Papad
Salad
''',
  'bakery': '''
#Breads|p|1905|0
White bread
Brown bread
Milk bread
Multigrain bread
Pav|pk
Burger bun
Pizza base
Garlic bread||1905|5
Fruit bread||1905|5
#Cakes & pastries|p|1905|5
Black forest cake|k
Pineapple cake|k
Chocolate truffle cake|k
Butterscotch cake|k
Red velvet cake|k
Plum cake
Cup cake
Pastry
Brownie
Muffin
Swiss roll
Donut
Cake slice
Birthday candles|pk|3406
#Biscuits & cookies|k|1905|5
Butter cookies
Coconut cookies
Osmania biscuits
Salt biscuits
Jeera biscuits
Rusk
Toast
Khari
Nankhatai
#Savouries|p|2106|5
Veg puff
Egg puff
Chicken puff
Samosa
Kachori
Sandwich
Burger
Pizza slice
Vada pav
Patties
#Sweets|k|2106|5
Kaju katli
Gulab jamun
Rasgulla
Mysore pak
Laddu
Motichoor laddu
Jalebi
Barfi
Milk peda
Soan papdi
Halwa
Rasmalai
Kalakand
Mixed sweets
Dry fruit sweets
#Namkeen|k|2106|5
Mixture
Murukku
Sev
Bhujia
Chakli
Kara boondi
Banana chips||2008
#Beverages|p|2202|5
Tea||996331
Coffee||996331
Milkshake||2202
Lassi||0403
Fresh juice||2009
Cold drink||2202|40
Water bottle||2201
''',
  'fruits_veg': '''
#Vegetables|k|0709|0
Tomato||0702
Onion||0703
Potato||0701
Garlic||0703
Ginger||0910
Green chilli
Carrot||0706
Beans||0708
Cabbage||0704
Cauliflower||0704
Brinjal
Lady's finger (okra)
Capsicum
Cucumber||0707
Bottle gourd
Bitter gourd
Ridge gourd
Pumpkin
Drumstick
Beetroot||0706
Radish||0706
Sweet potato||0714
Green peas||0708
Mushroom
Raw banana||0803
Lemon||0805
Coriander leaves|p
Mint leaves|p
Curry leaves|p
Spinach
Methi leaves
Spring onion||0703
Sweet corn||0710
#Fruits|k|0810|0
Apple||0808
Banana|dz|0803
Orange||0805
Mosambi||0805
Grapes||0806
Pomegranate
Papaya||0807
Watermelon||0807
Muskmelon||0807
Pineapple||0804
Mango||0804
Guava||0804
Sapota
Pear||0808
Kiwi
Custard apple
Strawberry|pk
Coconut|p|0801
Tender coconut|p|0801
#Dairy|p|0401|0
Milk 500 ml|pk
Milk 1 L|pk
Curd|k|0403|5
Paneer|k|0406
Butter||0405|5
Ghee|l|0405|5
Cheese||0406|5
Fresh cream||0401|5
Buttermilk||0403
Lassi||0403|5
Flavoured milk||0402|5
Khoa|k|0406|5
#Eggs & meat|k|0207|0
Eggs|dz|0407
Chicken
Chicken boneless
Mutton||0204
Fish||0302
Prawns||0306
#Flowers|p|0603|0
Flower garland
Loose flowers|k
Rose bunch
Tulsi leaves
''',
  'clothing': '''
#Men|p|6205|5
Formal shirt
Casual shirt
T-shirt||6109
Polo T-shirt||6105
Jeans||6203
Trousers||6203
Track pants||6103
Shorts||6203
Kurta||6211
Pyjama||6107
Blazer||6203
Sweater||6110
Jacket||6201
Vest||6109
Briefs|pk|6107
Boxers||6107
Lungi||5208
Dhoti||5208
#Women|p|6204|5
Saree||5208
Silk saree||5007
Salwar suit
Kurti||6211
Leggings||6104
Palazzo
Top||6106
Blouse||6206
Dress
Nightie||6108
Dupatta||6214
Skirt
Jeans||6204
Shawl||6214
Bra||6212
Panties|pk|6108
#Kids|p|6111|5
Baby romper
Baby frock
Kids T-shirt||6109
Kids shorts
Kids jeans||6203
School uniform shirt||6205
School uniform skirt||6204
School uniform trousers||6203
Kids nightwear||6107
#Accessories|p|6115|5
Socks|pr
Handkerchief|pk|6213
Cap||6505
Belt||4203|18
Tie||6215
Muffler||6117
Gloves|pr|6116
Raincoat||6201
Umbrella||6601|5
#Home textiles|p|6302|5
Bedsheet
Double bedsheet
Pillow cover
Towel
Bath towel
Hand towel
Blanket||6301
Quilt||9404
Curtain||6303
Doormat||5705
Table cloth
#Fabric|mt|5208|5
Cotton fabric
Shirting fabric
Suiting fabric||5515
Lining cloth||5407
Running material
''',
  'footwear': '''
#Men|pr|6403|5
Formal shoes
Casual shoes||6404
Sports shoes||6404
Sneakers||6404
Sandals
Slippers||6402
Flip-flops||6402
Loafers
Boots
Kolhapuri chappal
#Women|pr|6403|5
Heels
Flats||6404
Ballerinas||6404
Wedges
Sandals
Slippers||6402
Sports shoes||6404
Juttis
Bellies||6404
#Kids|pr|6404|5
School shoes||6403
Kids sandals
Kids sports shoes
Baby booties
Kids slippers||6402
Gumboots||6401
#Care & accessories|p|3405|18
Shoe polish
Shoe brush||9603
Shoe laces|pr|6307|5
Socks|pr|6115|5
Insoles|pr|6406|5
Shoe bag||4202
Shoe deodoriser||3307
''',
  'jewellery': '''
#Gold jewellery|p|7113|3
Gold chain
Gold necklace
Gold mangalsutra
Gold bangles|pr
Gold bracelet
Gold ring
Gold earrings|pr
Gold studs|pr
Gold jhumka|pr
Gold pendant
Gold nose pin
Gold anklet|pr
Gold kada
Gold haram
#Silver|p|7113|3
Silver anklets (payal)|pr
Silver toe rings|pr
Silver chain
Silver bracelet
Silver ring
Silver pooja items||7114
Silver glass||7114
Silver plate||7114
#Diamond & stones|p|7113|3
Diamond ring
Diamond earrings|pr
Diamond pendant
Diamond nose pin
Gemstone ring
#Coins & bars|p|7118|3
Gold coin
Silver coin
Gold bar||7108
Silver bar||7106
#Imitation & fashion|p|7117|3
Imitation necklace set|set
Imitation earrings|pr
Imitation bangles|set
Oxidised jewellery
#Services|p|9988|5
Making / job work
Repair & polishing
Ring resizing
Ear piercing||9997|18
''',
  'cosmetics': '''
#Skin care|p|3304|18
Face cream
Fairness cream
Moisturiser
Sunscreen
Face wash
Face serum
Toner
Face pack
Body lotion
Aloe vera gel
Lip balm
Night cream
Face scrub
Petroleum jelly||2712
#Hair care|p|3305|5
Shampoo
Conditioner
Hair oil
Hair serum||3305|18
Hair gel||3305|18
Hair colour||3305|18
Henna||1404
Hair clips|pk|9615
Hair band|p|9615
Comb||9615
Hair brush||9603
#Makeup|p|3304|18
Lipstick
Lip gloss
Kajal
Eyeliner
Mascara
Foundation
Compact powder
Primer
Concealer
Blush
Eyeshadow palette
Nail polish
Nail polish remover||3304
Makeup remover
Makeup brush set||9603
Beauty blender||3926
#Fragrance & deodorant|p|3303|18
Perfume
Body spray||3307
Deodorant||3307
Roll-on||3307
Attar
#Bath & body|p|3401|5
Bath soap
Body wash||3401|18
Talcum powder||3304|18
Shaving cream||3307
Razor||8212|18
Hair removal cream||3307|18
Wax strips||3307|18
Loofah||4602
#Bangles & fancy|p|7018|0
Glass bangles|dz
Bindi|pk|3304
Sindoor||3304
Kumkum||3304
Metal bangles||7117|5
Earrings||7117|5
Necklace (imitation)||7117|5
Hair accessories||9615|5
Clutch||4202|18
Handbag||4202|18
Wallet||4202|18
Sunglasses||9004|18
Watch||9102|18
#Grooming|p|8510|18
Trimmer
Nail cutter||8214
Tweezers||8203
Mirror||7009
Manicure kit||8214
''',
  'mobiles': '''
#Phones & tablets|p|8517|18
Smartphone
Feature phone
Tablet||8471
Smartwatch
Refurbished smartphone
#Chargers & cables|p|8504|18
Mobile charger
Fast charger
Car charger
Wireless charger
USB-C cable||8544
Micro USB cable||8544
Lightning cable||8544
OTG adapter||8544
Power bank||8507
#Audio|p|8518|18
Wired earphones
Bluetooth earbuds
Neckband
Headphones
Bluetooth speaker
Aux cable||8544
#Protection & covers|p|3926|18
Back cover
Flip cover||4202
Tempered glass||7007
Camera lens protector||7007
Screen guard||3919
Mobile pouch||4202
#Storage & computer|p|8523|18
Memory card 32 GB
Memory card 64 GB
Pen drive 32 GB
Pen drive 64 GB
Card reader||8471
Mouse||8471
Keyboard||8471
Webcam||8525
Router||8517
#Gadgets|p|8516|18
Selfie stick||9620
Tripod||9620
Mobile holder||8302
Ring light||9405
Trimmer||8510
Hair dryer||8516
Smart band||8517
Battery (mobile)||8507
#Service|p|998713|18
Screen replacement
Battery replacement
Software update
Charging port repair
Data transfer
Mobile repair (labour)
''',
  'electronics': '''
#Kitchen appliances|p|8509|18
Mixer grinder
Wet grinder
Juicer
Hand blender
Electric kettle||8516
Induction cooktop||8516
Toaster||8516
Sandwich maker||8516
Microwave oven||8516
OTG oven||8516
Rice cooker||8516
Air fryer||8516
Water purifier||8421
Gas stove||7321
Chimney||8414
#Large appliances|p|8418|18
Refrigerator
Washing machine||8450
Air conditioner||8415
LED TV 32 inch||8528
LED TV 43 inch||8528
Water heater (geyser)||8516
Air cooler||8479
Dishwasher||8422
#Fans & lighting|p|8414|18
Ceiling fan
Table fan
Pedestal fan
Wall fan
Exhaust fan
LED bulb||8539
Emergency light||8513
Torch||8513
Decorative lights|set|9405
#Personal appliances|p|8516|18
Electric iron
Steam iron
Hair dryer
Hair straightener
Trimmer||8510
Electric shaver||8510
Room heater
#Power & accessories|p|8504|18
Inverter
Inverter battery||8507
Voltage stabiliser
UPS
Extension board||8536
Batteries AA|pk|8506
Batteries AAA|pk|8506
Remote control||8543
Set-top box||8528
#Service|p|998714|18
Installation charge
Repair charge
Annual maintenance
Delivery charge||996511
''',
  'hardware': '''
#Paints & finishes|l|3209|18
Interior emulsion
Exterior emulsion
Enamel paint||3208
Primer
Distemper|k|3209
Wall putty|k|3214
Wood polish||3208
Varnish||3208
Thinner||3814
Turpentine||3805
Paint brush|p|9603
Paint roller|p|9603
Sandpaper|p|6805
Masking tape|p|3919
Wall filler|k|3214
#Cement & building|bx|2523|18
Cement 50 kg bag
White cement|k|2523
Tile adhesive|k|3214
Waterproofing compound|l|3824
Tile grout|k|3824
Sand|k|2505|5
Bricks|p|6901|5
#Plumbing|p|3917|18
PVC pipe 1 inch
CPVC pipe
PVC elbow
PVC tee
PVC coupler
Ball valve||8481
Water tap||8481
Shower head||8481
Health faucet||8481
Angle valve||8481
Flexible hose||3917
Sink waste coupling||3922
Teflon tape||3919
Solvent cement||3506
Water tank||3925
#Fasteners & tools|p|7318|18
Screws|bx
Nails|k|7317
Nut and bolt set
Wall plugs|pk|3926
Hinges||8302
Tower bolt||8302
Door handle||8302
Padlock||8301
Door lock||8301
Hammer||8205
Screwdriver set||8205
Plier||8203
Spanner set||8204
Measuring tape||9017
Spirit level||9015
Hacksaw||8202
Hacksaw blade||8202
Drill bit set||8207
Electric drill||8467
Ladder||7616
Wheelbarrow||8716
#Electrical fittings|p|8536|18
Switch
Socket
Switch board||8538
MCB
Wire 1.5 sq mm|mt|8544
Wire 2.5 sq mm|mt|8544
Extension board
Plug top
LED bulb 9 W||8539
LED tube light||8539
Batten light||9405
Ceiling fan||8414
Exhaust fan||8414
Insulation tape||3919
Conduit pipe|mt|3917
Electric tester||9030
Doorbell||8531
#Sanitary & tiles|p|6910|18
Wash basin
Western toilet
Indian toilet
Floor tiles|bx|6907
Wall tiles|bx|6907
Bathroom mirror||7009
Towel rod||7324
Soap dish||3924
#Glass, wood & sheets|p|4412|18
Plywood sheet
Laminate sheet||4823
Glass sheet||7005
Aluminium section|k|7604
GI sheet||7210
Wire mesh|mt|7314
''',
  'stationery': '''
#Notebooks & paper|p|4820|0
Long notebook 172 pages
Long notebook 200 pages
Short notebook
Ruled notebook
Unruled notebook
Graph book
Drawing book
Practical record book
Exercise book
Spiral notebook||4820|18
Register||4820|18
Diary||4820|18
A4 paper ream|pk|4802|18
Chart paper||4802|18
Colour paper|pk|4802|18
Sticky notes||4820|18
Brown cover paper|pk|4823|18
#Pens & pencils|p|9608|18
Ball pen
Gel pen
Fountain pen
Ink refill
Ink bottle||3215
Marker||9608
Whiteboard marker
Highlighter
Sketch pens|pk
Pencil||9609|0
Mechanical pencil||9608
Pencil leads|pk|9609|0
Crayons|pk|9609|0
Oil pastels|pk|9609|0
Colour pencils|pk|9609|0
Watercolours||3213
Paint brush set||9603
#Desk & geometry|p|8214|0
Sharpener
Eraser||4016
Ruler 30 cm||9017
Geometry box||9017
Scale set||9017
Compass||9017
Protractor||9017
Scissors||8213
Glue stick||3506
Liquid glue||3506
Cello tape||3919
Stapler||8472
Stapler pins|bx|7317
Paper clips|bx|7319
Push pins|bx|7319
Calculator||8470
Punch machine||8472
Cutter||8211
#Files & folders|p|4820|18
File folder
Box file
Clear bag
Report file
Envelope|pk|4817
Index divider
Exam pad||4820
Clip board||4820
#School & bags|p|4202|18
School bag
Lunch box||3924
Water bottle||3924
Pencil box||3926
Name labels|pk|4821
Books cover|pk|3926
#Books & printing|p|4901|0
Textbook
Guide book
Dictionary
Story book
Children's colouring book||4903
Atlas||4905
Map chart||4905
Globe||4905
Photocopy (per page)||998912|18
Printout (per page)||998912|18
Lamination||998912|18
Spiral binding||998912|18
''',
  'optical': '''
#Frames|p|9003|5
Full-rim frame
Half-rim frame
Rimless frame
Kids frame
Metal frame
Acetate frame
#Lenses|pr|9001|5
Single vision lenses
Bifocal lenses
Progressive lenses
Blue-cut lenses
Photochromic lenses
Anti-glare lenses
High-index lenses
#Contact lenses|pk|9001|5
Daily contact lenses
Monthly contact lenses
Toric contact lenses
Coloured contact lenses
#Sunglasses|p|9004|18
Sunglasses
Polarised sunglasses
Kids sunglasses
#Care & accessories|p|9003|18
Lens solution|bt|3307
Lens cleaning spray|bt|3402
Microfibre cloth
Spectacle case|p|4202
Spectacle chain
Nose pads
#Services|nos|999312|0
Eye test
Frame repair||998729|18
Lens fitting||998729|18
''',
  'sweets': '''
#Milk sweets|k|2106|5
Kaju katli
Rasgulla
Gulab jamun
Rasmalai
Kalakand
Barfi
Milk cake
Peda
Sandesh
Cham cham
#Other sweets|k|2106|5
Motichoor laddu
Besan laddu
Boondi laddu
Jalebi
Soan papdi
Mysore pak
Halwa
Ghevar
Balushahi
Dry fruit sweets
#Namkeen|k|2106|5
Bhujia
Mixture
Aloo bhujia
Moong dal
Chakli
Mathri
Sev
Peanuts masala||2008
#Snacks|p|2106|5
Samosa
Kachori
Dhokla|k
Khandvi|k
#Dry fruits|k|0801|5
Cashews
Almonds||0802
Raisins||0806
Pistachios||0802
#Gift packs|bx|2106|5
Sweet gift box
Dry fruit gift box||0802
''',
  'dairy': '''
#Milk|l|0401|0
Cow milk
Buffalo milk
Toned milk
Full cream milk
Double toned milk
Milk packet|pk
#Curd & buttermilk|k|0403|0
Curd
Buttermilk|l
Lassi|l||5
Shrikhand||0403|5
#Paneer & cheese|k|0406|0
Paneer
Cheese slices|pk||5
Cheese block|p||5
Khoa
#Ghee & butter|k|0405|5
Cow ghee
Buffalo ghee
Butter|p
White butter
Cream|l|0401|5
#Ice cream|p|2105|5
Ice cream cup
Ice cream family pack|pk
Kulfi
''',
  'salon': '''
#Hair|nos|999721|5
Haircut (men)
Haircut (women)
Kids haircut
Beard trim
Shave
Hair wash
Hair colour
Hair spa
Keratin treatment
Hair straightening
Blow dry
#Skin|nos|999722|5
Facial
Clean-up
Bleach
De-tan
Threading
Waxing (arms)
Waxing (full body)
#Hands & feet|nos|999722|5
Manicure
Pedicure
Nail art
#Bridal & makeup|nos|999722|5
Party makeup
Bridal makeup
Saree draping
Mehendi
#Products|p|3305|5
Shampoo
Hair oil
Hair serum||3305|18
Face wash||3304|18
Face cream||3304|18
Hair colour pack||3305|18
''',
  'services': '''
#Repairs|nos|998719|18
Repair charge
Visit charge
Installation
Service charge
AC service||998727
Mobile repair||998713
Computer repair||998713
Appliance repair||998719
Vehicle repair||998714
#Classes & tuition|nos|999293|18
Monthly tuition fee
Admission fee
Exam fee
Course fee
Coaching class|hr
#Professional work|hr|998311|18
Consultation
Design work||998391
Accounting work||998222
Legal fee||998213
Photography||998381|18
Event service||998596
#Labour & cleaning|nos|998533|18
Cleaning
Labour charge||998519
Delivery charge||996511
Packing charge||9985
''',
  'xerox_print': '''
#Photocopy|nos|998912|18
Xerox (black and white)
Xerox (colour)
Xerox both sides
A3 xerox
#Printing|nos|998912|18
Print (black and white)
Print (colour)
Photo print
Visiting cards|bx
Flex banner|sqft
Sticker printing
Letterhead printing|pk
Wedding cards
#Finishing|nos|998912|18
Lamination
Spiral binding
Hard binding
Scanning
Passport photos|set|998385
ID card printing
#Online services|nos|998599|18
Form filling
Online application
Typing|hr
#Paper & supplies|p|4802|5
A4 paper ream|pk
Photo paper|pk
Envelope||4817|18
File folder||4820|18
''',
  'building': '''
#Cement & sand|bag|2523|18
Cement (OPC)
Cement (PPC)
White cement
Sand|t|2505|5
River sand|t|2505|5
M-sand|t|2517|5
Aggregate (20 mm)|t|2517|5
Bricks|nos|6901|5
Fly ash bricks|nos|6815|5
Blocks|nos|6810|18
#Steel|k|7214|18
TMT bars
Binding wire
MS angle
MS pipe||7306
Roofing sheet|p|7210
#Wood & board|p|4412|18
Plywood
Block board
MDF board||4411
Laminate sheet||4823
Door||4418
Veneer||4408
#Tiles & stone|sqft|6907|18
Floor tiles
Wall tiles
Vitrified tiles
Granite||6802
Marble||6802
Tile adhesive|bag|3214
#Paint|l|3209|18
Emulsion paint
Enamel paint
Primer
Putty|bag|3214
Waterproofing|l|3214
#Plumbing & electrical|p|3917|18
PVC pipe
CPVC pipe
Pipe fittings
Water tank|p|3925
Wire|roll|8544
Switches|p|8536
''',
  'auto_parts': '''
#Engine & oil|p|8708|18
Engine oil|l|2710
Gear oil|l|2710
Coolant|l|3820
Oil filter||8421
Air filter||8421
Spark plug||8511
Clutch plate
#Brakes|p|8708|18
Brake pads
Brake shoes
Brake oil|bt|3819
Brake cable
#Tyres & tubes|p|4011|18
Bike tyre
Car tyre
Tube||4013
Puncture kit||4016
#Electrical|p|8512|18
Battery||8507
Headlight bulb||8539
Indicator
Horn
Wiring kit||8544
#Body & accessories|p|8714|18
Chain sprocket kit
Mirror
Seat cover||6304
Helmet||6506|5
Mobile holder
Car perfume||3307
#Service|nos|998714|18
General service
Washing
Wheel alignment
Labour charge
''',
  'toys': '''
#Soft & plush toys|p|9503|12
Teddy bear
Plush doll
Soft animal toy
Cushion toy
#Action figures & dolls|p|9503|12
Action figure
Doll set
Kitchen play set
Doctor set
Remote control car||9503|18
Die-cast metal car
#Board games & puzzles|p|9503|12
Ludo & snakes board
Chess set
Carrom board||9504|18
Jigsaw puzzle
Building blocks
Rubiks cube
UNO cards||9504
#Outdoor & sports|p|9506|12
Cricket bat (plastic)
Football
Badminton racket
Skipping rope
Bubble maker||9503
Water gun||9503
#Party & return gifts|p|9503|18
Birthday return gift pack|pk
Slime & clay kit
Colouring & craft kit
''',
  'other': '''
#Popular essentials|p|9997|18
General item
Gift item
Packed item|pk
Combo pack|pk
Service charge|nos|9985|18
Delivery charge|nos|996511|18
Packing charge|nos|9985|18
''',
};
