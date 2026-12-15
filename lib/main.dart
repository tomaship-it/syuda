import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const SyudaApp());
}

const Color orange = Color(0xFFFF6B35);
const Color dark = Color(0xFF252525);
const Color cream = Color(0xFFFFF8F3);

class SyudaApp extends StatelessWidget {
  const SyudaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Сюда!',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: cream,
        colorScheme: ColorScheme.fromSeed(seedColor: orange),
        fontFamily: 'Arial',
      ),
      home: const HomePage(),
    );
  }
}

class Food {
  final String name;
  final String description;
  final int price;
  final String emoji;
  final String category;

  const Food(
    this.name,
    this.description,
    this.price,
    this.emoji,
    this.category,
  );
}

const List<Food> foods = [
  Food('Бургер классический', 'Сочная котлета, сыр и свежие овощи', 390, '🍔', 'Бургеры'),
  Food('Пицца Пепперони', 'Моцарелла, томаты и пепперони', 590, '🍕', 'Пицца'),
  Food('Картофель фри', 'Хрустящий золотистый картофель', 190, '🍟', 'Закуски'),
  Food('Суши сет', 'Набор любимых роллов', 790, '🍣', 'Суши'),
  Food('Цезарь', 'Курица, салат, сыр и соус', 350, '🥗', 'Салаты'),
  Food('Капучино', 'Нежный кофе с молочной пенкой', 180, '☕', 'Напитки'),
];

const List<String> categories = [
  'Все', 'Бургеры', 'Пицца', 'Суши', 'Закуски', 'Салаты', 'Напитки',
];

class OrderRecord {
  final List<String> items;
  final int total;
  final String address;
  final DateTime createdAt;

  OrderRecord({
    required this.items,
    required this.total,
    required this.address,
    required this.createdAt,
  });
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String selectedCategory = 'Все';
  String deliveryAddress = 'Укажите адрес доставки';
  final Map<Food, int> cart = {};
  final List<OrderRecord> orderHistory = [];

  int selectedTab = 0;
  String profileName = 'Гость';
  String profileEmail = '';
  String birthDate = '';
  String phone = '';
  String? savedCardLast4;
  bool isGoogleUser = false;
  bool isSigningIn = false;

  int get cartCount => cart.values.fold(0, (sum, quantity) => sum + quantity);

  int get total =>
      cart.entries.fold(0, (sum, item) => sum + item.key.price * item.value);

  void addFood(Food food) {
    setState(() {
      cart[food] = (cart[food] ?? 0) + 1;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${food.name} добавлено в корзину'),
        duration: const Duration(milliseconds: 900),
      ),
    );
  }

  void showAddressDialog() {
    final controller = TextEditingController(
      text: deliveryAddress == 'Укажите адрес доставки' ? '' : deliveryAddress,
    );

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Адрес доставки'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Улица, дом, квартира',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                setState(() => deliveryAddress = controller.text.trim());
              }
              Navigator.pop(dialogContext);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  Future<void> signInWithGoogle() async {
    setState(() => isSigningIn = true);
    try {
      await GoogleSignIn.instance.initialize();
      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuth = googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );
      final userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final user = userCredential.user;

      if (!mounted) return;
      setState(() {
        isGoogleUser = true;
        profileName = user?.displayName ?? 'Пользователь Google';
        profileEmail = user?.email ?? '';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Вход через Google выполнен')),
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось войти: ${error.message ?? error.code}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка входа Google: $error')),
      );
    } finally {
      if (mounted) setState(() => isSigningIn = false);
    }
  }

  Future<void> signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Локальный гостевой режим всё равно будет включён ниже.
    }
    if (!mounted) return;
    setState(() {
      isGoogleUser = false;
      profileName = 'Гость';
      profileEmail = '';
    });
  }

  void openCheckout() {
    if (cart.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutPage(
          items: Map<Food, int>.from(cart),
          total: total,
          address: deliveryAddress,
          initialSavedCard: savedCardLast4,
          onOrderPlaced: (last4, rememberCard) {
            setState(() {
              orderHistory.insert(
                0,
                OrderRecord(
                  items: cart.entries
                      .map((entry) => '${entry.key.name} × ${entry.value}')
                      .toList(),
                  total: total,
                  address: deliveryAddress,
                  createdAt: DateTime.now(),
                ),
              );
              if (rememberCard && last4 != null) {
                savedCardLast4 = last4;
              }
              cart.clear();
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: cream,
        title: const Text(
          'Сюда!',
          style: TextStyle(
            color: orange,
            fontSize: 30,
            fontWeight: FontWeight.w900,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => setState(() => selectedTab = 2),
            icon: const Icon(Icons.person_outline, color: dark, size: 28),
          ),
        ],
      ),
      body: selectedTab == 2 ? buildProfile() : buildHome(),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFEEEEEE))),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navItem(Icons.home_outlined, 'Главная', 0),
            InkWell(
              onTap: showCart,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Badge(
                    isLabelVisible: cartCount > 0,
                    label: Text('$cartCount'),
                    child: const Icon(Icons.shopping_bag_outlined),
                  ),
                  const Text('Корзина'),
                ],
              ),
            ),
            _navItem(Icons.person_outline, 'Профиль', 2),
          ],
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int tab) {
    final selected = selectedTab == tab;
    return InkWell(
      onTap: () => setState(() => selectedTab = tab),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: selected ? orange : dark),
          Text(label, style: TextStyle(color: selected ? orange : dark)),
        ],
      ),
    );
  }

  Widget buildHome() {
    final visibleFoods = selectedCategory == 'Все'
        ? foods
        : foods.where((food) => food.category == selectedCategory).toList();

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        InkWell(
          onTap: showAddressDialog,
          child: Container(
            padding: const EdgeInsets.all(15),
            margin: const EdgeInsets.only(bottom: 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_on, color: orange),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Доставка по адресу'),
                      Text(
                        deliveryAddress,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.edit, color: orange),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: orange,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Голодны?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Любимая еда уже рядом ❤️',
                style: TextStyle(color: Colors.white, fontSize: 17),
              ),
              SizedBox(height: 14),
              Text(
                'Заказывай — доставим!',
                style: TextStyle(color: Colors.white, fontSize: 15),
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),
        const Text(
          'Категории',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: dark),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 45,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = categories[index];
              final selected = selectedCategory == category;
              return ChoiceChip(
                label: Text(category),
                selected: selected,
                selectedColor: orange,
                backgroundColor: Colors.white,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : dark,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => setState(() => selectedCategory = category),
              );
            },
          ),
        ),
        const SizedBox(height: 25),
        const Text(
          'Популярное меню',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: dark),
        ),
        const SizedBox(height: 12),
        ...visibleFoods.map(
          (food) => FoodCard(food: food, onAdd: () => addFood(food)),
        ),
      ],
    );
  }

  Widget buildProfile() {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Мой профиль',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: dark),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: cream,
                child: Icon(
                  isGoogleUser ? Icons.account_circle : Icons.person_outline,
                  color: orange,
                  size: 42,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                profileName,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              Text(
                isGoogleUser ? profileEmail : 'Гостевой режим',
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 14),
              if (!isGoogleUser)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: isSigningIn ? null : signInWithGoogle,
                    style: FilledButton.styleFrom(backgroundColor: orange),
                    icon: const Icon(Icons.login),
                    label: Text(isSigningIn ? 'Выполняется вход...' : 'Войти через Google'),
                  ),
                )
              else
                TextButton.icon(
                  onPressed: signOut,
                  icon: const Icon(Icons.logout),
                  label: const Text('Выйти из аккаунта'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _profileSection(
          title: 'Личные данные',
          children: [
            _profileTile(Icons.person_outline, 'Имя', profileName),
            _profileTile(Icons.email_outlined, 'Электронная почта',
                profileEmail.isEmpty ? 'Не указана' : profileEmail),
            _profileTile(Icons.cake_outlined, 'Дата рождения',
                birthDate.isEmpty ? 'Не указана' : birthDate,
                onTap: editBirthDate),
            _profileTile(Icons.phone_outlined, 'Телефон',
                phone.isEmpty ? 'Не указан' : phone,
                onTap: editPhone),
          ],
        ),
        const SizedBox(height: 14),
        _profileSection(
          title: 'Доставка и оплата',
          children: [
            _profileTile(
              Icons.location_on_outlined,
              'Адрес доставки',
              deliveryAddress,
              onTap: showAddressDialog,
            ),
            _profileTile(
              Icons.credit_card_outlined,
              'Банковская карта',
              savedCardLast4 == null
                  ? 'Карта не сохранена'
                  : 'Демо-карта •••• $savedCardLast4',
            ),
          ],
        ),
        const SizedBox(height: 14),
        _profileSection(
          title: 'Мои заказы',
          children: orderHistory.isEmpty
              ? const [
                  ListTile(
                    leading: Icon(Icons.receipt_long, color: orange),
                    title: Text('Заказов пока нет'),
                    subtitle: Text('Здесь появятся оформленные заказы'),
                  ),
                ]
              : orderHistory.map((order) {
                  return ListTile(
                    leading: const Icon(Icons.receipt_long, color: orange),
                    title: Text('${order.total} ₽'),
                    subtitle: Text(
                      '${order.items.join(', ')}\n${order.address}\n${order.createdAt.day}.${order.createdAt.month}.${order.createdAt.year}',
                    ),
                    isThreeLine: true,
                  );
                }).toList(),
        ),
      ],
    );
  }

  Widget _profileSection({required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _profileTile(IconData icon, String title, String value, {VoidCallback? onTap}) {
    return ListTile(
      leading: Icon(icon, color: orange),
      title: Text(title),
      subtitle: Text(value),
      trailing: onTap == null ? null : const Icon(Icons.edit, size: 18),
      onTap: onTap,
    );
  }

  void editBirthDate() => _editProfileField(
        title: 'Дата рождения',
        hint: 'Например, 15.08.1995',
        initial: birthDate,
        onSave: (value) => setState(() => birthDate = value),
      );

  void editPhone() => _editProfileField(
        title: 'Номер телефона',
        hint: '+7 900 000-00-00',
        initial: phone,
        onSave: (value) => setState(() => phone = value),
      );

  void _editProfileField({
    required String title,
    required String hint,
    required String initial,
    required ValueChanged<String> onSave,
  }) {
    final controller = TextEditingController(text: initial);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(hintText: hint, border: const OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Отмена')),
          FilledButton(
            onPressed: () {
              onSave(controller.text.trim());
              Navigator.pop(dialogContext);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void showCart() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, refreshSheet) => Padding(
          padding: const EdgeInsets.all(20),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Моя корзина',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 15),
                if (cart.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(25),
                    child: Text('Корзина пока пуста 🛒'),
                  ),
                ...cart.entries.map(
                  (entry) => ListTile(
                    title: Text(entry.key.name),
                    subtitle: Text('${entry.key.price} ₽ за шт.'),
                    leading: Text(entry.key.emoji, style: const TextStyle(fontSize: 28)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () {
                            setState(() {
                              if (entry.value > 1) {
                                cart[entry.key] = entry.value - 1;
                              } else {
                                cart.remove(entry.key);
                              }
                            });
                            refreshSheet(() {});
                          },
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text('${entry.value}'),
                        IconButton(
                          onPressed: () {
                            setState(() => cart[entry.key] = entry.value + 1);
                            refreshSheet(() {});
                          },
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Итого: $total ₽',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: orange,
                      padding: const EdgeInsets.all(15),
                    ),
                    onPressed: cart.isEmpty
                        ? null
                        : () {
                            Navigator.pop(sheetContext);
                            if (deliveryAddress == 'Укажите адрес доставки') {
                              showAddressDialog();
                              return;
                            }
                            openCheckout();
                          },
                    child: const Text('Перейти к оформлению'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CheckoutPage extends StatefulWidget {
  final Map<Food, int> items;
  final int total;
  final String address;
  final String? initialSavedCard;
  final void Function(String? last4, bool rememberCard) onOrderPlaced;

  const CheckoutPage({
    super.key,
    required this.items,
    required this.total,
    required this.address,
    required this.initialSavedCard,
    required this.onOrderPlaced,
  });

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final formKey = GlobalKey<FormState>();
  final cardNumberController = TextEditingController();
  final expiryController = TextEditingController();
  final cvvController = TextEditingController();
  final nameController = TextEditingController();
  bool rememberCard = false;
  bool isProcessing = false;

  @override
  void dispose() {
    cardNumberController.dispose();
    expiryController.dispose();
    cvvController.dispose();
    nameController.dispose();
    super.dispose();
  }

  String digitsOnly(String value) => value.replaceAll(RegExp(r'\D'), '');

  void pay() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => isProcessing = true);

    // Демонстрация: настоящий платёж не выполняется.
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final digits = digitsOnly(cardNumberController.text);
    final last4 = digits.length >= 4 ? digits.substring(digits.length - 4) : null;

    widget.onOrderPlaced(last4, rememberCard);
    if (!mounted) return;
    setState(() => isProcessing = false);

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => OrderSuccessPage(total: widget.total),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Оформление заказа'), backgroundColor: cream),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            _section(
              'Ваш заказ',
              [
                ...widget.items.entries.map(
                  (entry) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Text(entry.key.emoji, style: const TextStyle(fontSize: 27)),
                    title: Text(entry.key.name),
                    subtitle: Text('${entry.value} × ${entry.key.price} ₽'),
                    trailing: Text('${entry.value * entry.key.price} ₽'),
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Итого к оплате', style: TextStyle(fontWeight: FontWeight.bold)),
                  trailing: Text(
                    '${widget.total} ₽',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: orange),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _section(
              'Доставка',
              [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.location_on, color: orange),
                  title: const Text('Адрес доставки'),
                  subtitle: Text(widget.address),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _section(
              'Демо-оплата картой',
              [
                const Text(
                  'Это демонстрационный экран. Деньги не списываются. Используй только тестовые данные, не вводи настоящую банковскую карту.',
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Имя на карте', border: OutlineInputBorder()),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Укажи имя' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: cardNumberController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Номер тестовой карты', hintText: '0000 0000 0000 0000', border: OutlineInputBorder()),
                  validator: (value) {
                    final digits = digitsOnly(value ?? '');
                    return digits.length < 12 ? 'Введи тестовый номер карты' : null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: expiryController,
                        keyboardType: TextInputType.datetime,
                        decoration: const InputDecoration(labelText: 'Срок действия', hintText: 'ММ/ГГ', border: OutlineInputBorder()),
                        validator: (value) => value == null || value.trim().isEmpty ? 'Укажи срок' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: cvvController,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: 'CVV (демо)', border: OutlineInputBorder()),
                        validator: (value) => value == null || value.length < 3 ? '3 цифры' : null,
                      ),
                    ),
                  ],
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: rememberCard,
                  activeColor: orange,
                  onChanged: (value) => setState(() => rememberCard = value ?? false),
                  title: const Text('Запомнить карту в профиле'),
                  subtitle: const Text('Сохранятся только последние 4 цифры. Номер и CVV не сохраняются.'),
                ),
                if (widget.initialSavedCard != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Ранее сохранённая демо-карта: •••• ${widget.initialSavedCard}'),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: isProcessing ? null : pay,
                style: FilledButton.styleFrom(
                  backgroundColor: orange,
                  padding: const EdgeInsets.all(16),
                ),
                child: Text(isProcessing ? 'Обработка...' : 'Подтвердить демо-заказ · ${widget.total} ₽'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class OrderSuccessPage extends StatelessWidget {
  final int total;

  const OrderSuccessPage({super.key, required this.total});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Заказ оформлен'), backgroundColor: cream),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 82),
              const SizedBox(height: 18),
              const Text(
                'Спасибо за заказ!',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text('Демо-заказ на сумму $total ₽ создан. Оплата не производилась.'),
              const SizedBox(height: 22),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: orange),
                onPressed: () => Navigator.pop(context),
                child: const Text('Вернуться в приложение'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FoodCard extends StatelessWidget {
  final Food food;
  final VoidCallback onAdd;

  const FoodCard({super.key, required this.food, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          Container(
            width: 76,
            height: 76,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(17)),
            child: Text(food.emoji, style: const TextStyle(fontSize: 43)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(food.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 5),
                Text(food.description, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 8),
                Text(
                  '${food.price} ₽',
                  style: const TextStyle(color: orange, fontWeight: FontWeight.bold, fontSize: 17),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onAdd,
            icon: const Icon(Icons.add_circle, color: orange, size: 34),
          ),
        ],
      ),
    );
  }
}

