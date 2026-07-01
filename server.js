const express = require('express');
const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const cors = require('cors');

const app = express();
const JWT_SECRET = 'ecommerce_secret_key_2024';
const MONGO_URI = 'mongodb://127.0.0.1:27017/test';

app.use(cors());
app.use(express.json());

// ─── CONNECT TO MONGODB ───────────────────────────────────────────────────────
mongoose.connect(MONGO_URI)
  .then(() => console.log('MongoDB connected'))
  .catch(err => console.error('MongoDB connection error:', err));

// ─── SCHEMAS ──────────────────────────────────────────────────────────────────
const userSchema = new mongoose.Schema({
  name:            { type: String, required: true },
  email:           { type: String, required: true, unique: true },
  password:        { type: String, required: true },
  phoneNumber:     { type: String, default: '' },
  city:            { type: String, default: '' },
  state:           { type: String, default: '' },
  profileProgress: { type: Number, default: 0 },
  createdOn:       { type: Date, default: Date.now },
});

userSchema.pre('save', async function () {
  if (!this.isModified('password')) return;
  this.password = await bcrypt.hash(this.password, 10);
});

const productSchema = new mongoose.Schema({
  name:        { type: String, required: true },
  category:    { type: String, required: true },
  image:       { type: String, required: true },
  description: { type: String, required: true },
  price:       { type: Number, required: true },
  quantity:    { type: Number, default: 10 },
});

const cartSchema = new mongoose.Schema({
  user:     { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  product:  { type: mongoose.Schema.Types.ObjectId, ref: 'Product', required: true },
  quantity: { type: Number, default: 1 },
});

const orderItemSchema = new mongoose.Schema({
  product:  { type: mongoose.Schema.Types.ObjectId, ref: 'Product' },
  quantity: Number,
  price:    Number,
});

const orderSchema = new mongoose.Schema({
  user:           { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  items:          [orderItemSchema],
  total:          Number,
  address:        String,
  payment_method: String,
  status:         { type: String, default: 'Order Placed' },
  placed_at:      { type: Date, default: Date.now },
});

const favoriteSchema = new mongoose.Schema({
  user:    { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  product: { type: mongoose.Schema.Types.ObjectId, ref: 'Product', required: true },
});

const User     = mongoose.model('User', userSchema);
const Product  = mongoose.model('Product', productSchema);
const Cart     = mongoose.model('Cart', cartSchema);
const Order    = mongoose.model('Order', orderSchema);
const Favorite = mongoose.model('Favorite', favoriteSchema);

// ─── SEED PRODUCTS ────────────────────────────────────────────────────────────
const seedProducts = async () => {
  const count = await Product.countDocuments();
  if (count > 0) return;
  await Product.insertMany([
    { name: 'Classic Leather Jacket', category: 'Jackets', image: 'assets/jacket_pictures/1.PNG', description: 'A premium leather jacket with a sleek finish, perfect for all seasons.', price: 180, quantity: 10 },
    { name: 'Bomber Jacket',          category: 'Jackets', image: 'assets/jacket_pictures/2.PNG', description: 'Lightweight bomber jacket with ribbed cuffs and hem.', price: 150, quantity: 10 },
    { name: 'Denim Jacket',           category: 'Jackets', image: 'assets/jacket_pictures/3.PNG', description: 'Classic denim jacket with button-up front and chest pockets.', price: 120, quantity: 10 },
    { name: 'Puffer Jacket',          category: 'Jackets', image: 'assets/jacket_pictures/4.PNG', description: 'Warm puffer jacket with down filling. Ideal for cold weather.', price: 200, quantity: 10 },
    { name: 'Windbreaker Jacket',     category: 'Jackets', image: 'assets/jacket_pictures/5.PNG', description: 'Water-resistant windbreaker with adjustable hood.', price: 130, quantity: 10 },
    { name: 'Nike Air Max',           category: 'Sneakers', image: 'assets/sneakers/a.png', description: 'Iconic Air Max cushioning with a breathable mesh upper.', price: 180, quantity: 10 },
    { name: 'Adidas Ultraboost',      category: 'Sneakers', image: 'assets/sneakers/b.png', description: 'Responsive Boost midsole with a Primeknit upper.', price: 220, quantity: 10 },
    { name: 'Jordan 1 Retro',         category: 'Sneakers', image: 'assets/sneakers/c.png', description: 'The legendary Jordan 1 silhouette reborn.', price: 300, quantity: 10 },
    { name: 'Puma RS-X',              category: 'Sneakers', image: 'assets/sneakers/d.png', description: 'Bold RS-X design with chunky sole and multi-panel upper.', price: 110, quantity: 10 },
    { name: 'New Balance 574',        category: 'Sneakers', image: 'assets/sneakers/e.png', description: 'Classic 574 silhouette with ENCAP midsole technology.', price: 95, quantity: 10 },
  ]);
  console.log('Products seeded');
};

mongoose.connection.once('open', seedProducts);

// ─── AUTH MIDDLEWARE ──────────────────────────────────────────────────────────
const auth = (req, res, next) => {
  const token = req.headers.authorization?.split(' ')[1];
  if (!token) return res.status(401).json({ error: 'Unauthorized' });
  try {
    req.user = jwt.verify(token, JWT_SECRET);
    next();
  } catch {
    res.status(401).json({ error: 'Invalid token' });
  }
};

// ─── AUTH ROUTES ──────────────────────────────────────────────────────────────
app.post('/auth/register', async (req, res) => {
  const { name, email, password, phone } = req.body;
  if (!name || !email || !password)
    return res.status(400).json({ error: 'Name, email and password required' });
  try {
    const user = await new User({ name, email, password, phoneNumber: phone || '' }).save();
    const token = jwt.sign({ id: user._id, name: user.name, email: user.email }, JWT_SECRET, { expiresIn: '30d' });
    res.json({ token, user: { id: user._id, name: user.name, email: user.email, phoneNumber: user.phoneNumber, city: user.city, state: user.state } });
  } catch (e) {
    if (e.code === 11000) {
      res.status(400).json({ error: 'Email already exists' });
    } else {
      console.error('Register error:', e);
      res.status(500).json({ error: 'Registration failed. Please try again.' });
    }
  }
});

app.post('/auth/login', async (req, res) => {
  const { email, password } = req.body;
  const user = await User.findOne({ email });
  if (!user || !await bcrypt.compare(password, user.password))
    return res.status(401).json({ error: 'Invalid email or password' });
  const token = jwt.sign({ id: user._id, name: user.name, email: user.email }, JWT_SECRET, { expiresIn: '30d' });
  res.json({ token, user: { id: user._id, name: user.name, email: user.email, phoneNumber: user.phoneNumber, city: user.city, state: user.state } });
});

app.get('/auth/profile', auth, async (req, res) => {
  const user = await User.findById(req.user.id).select('-password');
  res.json(user);
});

app.put('/auth/profile', auth, async (req, res) => {
  const { name, phoneNumber, city, state } = req.body;
  await User.findByIdAndUpdate(req.user.id, { name, phoneNumber, city, state });
  res.json({ message: 'Profile updated' });
});

// ─── PRODUCT ROUTES ───────────────────────────────────────────────────────────
app.get('/products', async (req, res) => {
  const { category } = req.query;
  const filter = category && category !== 'All' ? { category } : {};
  const products = await Product.find(filter);
  res.json(products.map(p => ({ ...p.toObject(), id: p._id })));
});

app.get('/products/:id', async (req, res) => {
  const product = await Product.findById(req.params.id);
  if (!product) return res.status(404).json({ error: 'Product not found' });
  res.json({ ...product.toObject(), id: product._id });
});

// ─── CART ROUTES ──────────────────────────────────────────────────────────────
app.get('/cart', auth, async (req, res) => {
  const items = await Cart.find({ user: req.user.id }).populate('product');
  res.json(items.map(i => ({
    id: i._id,
    product_id: i.product._id,
    name: i.product.name,
    price: i.product.price,
    image: i.product.image,
    category: i.product.category,
    description: i.product.description,
    quantity: i.quantity,
  })));
});

app.post('/cart', auth, async (req, res) => {
  const { product_id, quantity } = req.body;
  const existing = await Cart.findOne({ user: req.user.id, product: product_id });
  if (existing) {
    existing.quantity += quantity;
    await existing.save();
  } else {
    await new Cart({ user: req.user.id, product: product_id, quantity }).save();
  }
  res.json({ message: 'Added to cart' });
});

app.put('/cart/:productId', auth, async (req, res) => {
  const { quantity } = req.body;
  if (quantity <= 0) {
    await Cart.findOneAndDelete({ user: req.user.id, product: req.params.productId });
  } else {
    await Cart.findOneAndUpdate({ user: req.user.id, product: req.params.productId }, { quantity });
  }
  res.json({ message: 'Cart updated' });
});

app.delete('/cart/:productId', auth, async (req, res) => {
  await Cart.findOneAndDelete({ user: req.user.id, product: req.params.productId });
  res.json({ message: 'Removed from cart' });
});

app.delete('/cart', auth, async (req, res) => {
  await Cart.deleteMany({ user: req.user.id });
  res.json({ message: 'Cart cleared' });
});

// ─── ORDER ROUTES ─────────────────────────────────────────────────────────────
app.get('/orders', auth, async (req, res) => {
  const orders = await Order.find({ user: req.user.id }).populate('items.product').sort({ _id: -1 });
  res.json(orders.map(o => ({
    id: o._id,
    total: o.total,
    address: o.address,
    payment_method: o.payment_method,
    status: o.status,
    placed_at: o.placed_at,
    items: o.items.map(i => ({
      product_id: i.product._id,
      name: i.product.name,
      image: i.product.image,
      category: i.product.category,
      description: i.product.description,
      price: i.price,
      quantity: i.quantity,
    })),
  })));
});

app.post('/orders', auth, async (req, res) => {
  const { address, payment_method, items, total } = req.body;
  const order = await new Order({
    user: req.user.id,
    items: items.map(i => ({ product: i.product_id, quantity: i.quantity, price: i.price })),
    total,
    address,
    payment_method,
  }).save();
  await Cart.deleteMany({ user: req.user.id });
  res.json({ id: order._id, ...order.toObject() });
});

app.put('/orders/:id/status', auth, async (req, res) => {
  await Order.findByIdAndUpdate(req.params.id, { status: req.body.status });
  res.json({ message: 'Status updated' });
});

// ─── FAVORITES ROUTES ─────────────────────────────────────────────────────────
app.get('/favorites', auth, async (req, res) => {
  const favs = await Favorite.find({ user: req.user.id }).populate('product');
  res.json(favs.map(f => ({ ...f.product.toObject(), id: f.product._id })));
});

app.post('/favorites/:productId', auth, async (req, res) => {
  try {
    await new Favorite({ user: req.user.id, product: req.params.productId }).save();
    res.json({ message: 'Added to favorites' });
  } catch {
    res.status(400).json({ error: 'Already in favorites' });
  }
});

app.delete('/favorites/:productId', auth, async (req, res) => {
  await Favorite.findOneAndDelete({ user: req.user.id, product: req.params.productId });
  res.json({ message: 'Removed from favorites' });
});

// ─── START ────────────────────────────────────────────────────────────────────
app.listen(3000, '0.0.0.0', () => console.log('Server running on http://0.0.0.0:3000'));
