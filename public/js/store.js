// ReadyBy Client State Manager (bridges localStorage prototype state with MySQL API endpoints)
const ReadyByStore = {
  init() {
    if (!localStorage.getItem('readyby_initialized')) {
      const defaultState = {
        user: {
          user_id: 1,
          full_name: 'Adina Naveed',
          student_id: '24010042',
          email: 'adina@university.edu',
          role: 'student',
          balance: 850
        },
        cafeterias: [
          { id: 1, name: 'Tapal Cafeteria', location: 'Main Campus • Meals & Chai', isOpen: true, kitchenStatus: 'normal', extraWait: 0, baseWait: 12, nextSlot: '1:15 PM', queueCount: 18, image: 'images/tapal.jpg' },
          { id: 2, name: 'Gritto', location: 'Central Courtyard • Grills & Wraps', isOpen: true, kitchenStatus: 'normal', extraWait: 0, baseWait: 8, nextSlot: '1:10 PM', queueCount: 10, image: 'images/gritto.jpg' },
          { id: 3, name: 'Sky Dhaba', location: 'Rooftop Terrace • Desi & Paratha', isOpen: true, kitchenStatus: 'normal', extraWait: 0, baseWait: 15, nextSlot: '1:20 PM', queueCount: 14, image: 'images/sky-dhaba.jpg' },
          { id: 4, name: 'Cafe2Go', location: 'Student Lounge • Coffee & Snacks', isOpen: false, kitchenStatus: 'normal', extraWait: 0, baseWait: 5, opensAt: 'Opens at 4:00 PM', nextSlot: '4:00 PM', queueCount: 0, image: 'images/cafe2go.jpg' }
        ],
        menus: {
          1: [
            { item_id: 101, name: 'Chicken Biryani', category: 'Meals', desc: 'Fragrant basmati rice, spiced chicken and cooling raita.', prep_time_mins: 8, price: 280, is_available: true },
            { item_id: 102, name: 'Chicken Karahi', category: 'Meals', desc: 'Tomato-rich chicken karahi with a freshly baked naan.', prep_time_mins: 10, price: 320, is_available: true },
            { item_id: 103, name: 'Zinger Burger', category: 'Meals', desc: 'Crispy chicken, fresh lettuce and our signature sauce.', prep_time_mins: 10, price: 250, is_available: false },
            { item_id: 104, name: 'Masala Fries', category: 'Snacks', desc: 'Golden, crispy fries tossed in our house masala.', prep_time_mins: 5, price: 100, is_available: true },
            { item_id: 105, name: 'Vegetable Samosa', category: 'Snacks', desc: 'Two crisp samosas with potato filling and mint chutney.', prep_time_mins: 4, price: 60, is_available: true },
            { item_id: 106, name: 'Mint Lemonade', category: 'Beverages', desc: 'Fresh lemon, crushed mint and ice. A refreshing classic.', prep_time_mins: 3, price: 90, is_available: true }
          ],
          2: [
            { item_id: 201, name: 'Smoky Chicken Wrap', category: 'Meals', desc: 'Grilled peri-peri chicken wrapped in toasted tortilla with garlic mayo.', prep_time_mins: 7, price: 260, is_available: true },
            { item_id: 202, name: 'Grilled Panini', category: 'Meals', desc: 'Melted cheddar, smoked turkey and pesto pressed to order.', prep_time_mins: 6, price: 290, is_available: true },
            { item_id: 203, name: 'Loaded Cheese Fries', category: 'Snacks', desc: 'Crinkle fries topped with jalapenos and warm cheese sauce.', prep_time_mins: 5, price: 150, is_available: true },
            { item_id: 204, name: 'Peach Iced Tea', category: 'Beverages', desc: 'Chilled brewed black tea infused with sweet peach.', prep_time_mins: 2, price: 110, is_available: true }
          ],
          3: [
            { item_id: 301, name: 'Aloo Cheese Paratha', category: 'Meals', desc: 'Crispy whole-wheat paratha stuffed with spiced potato and cheese.', prep_time_mins: 9, price: 160, is_available: true },
            { item_id: 302, name: 'Chicken Tikka Roll', category: 'Meals', desc: 'Charcoal-grilled tikka chunks rolled in flaky paratha with green chutney.', prep_time_mins: 8, price: 220, is_available: true },
            { item_id: 303, name: 'Doodh Patti Chai', category: 'Beverages', desc: 'Strong cardamom milk tea brewed fresh.', prep_time_mins: 4, price: 70, is_available: true }
          ],
          4: [
            { item_id: 401, name: 'Iced Caramel Latte', category: 'Beverages', desc: 'Double-shot espresso over cold milk and caramel drizzle.', prep_time_mins: 3, price: 240, is_available: true },
            { item_id: 402, name: 'Chicken Club Sandwich', category: 'Meals', desc: 'Triple-layered toasted sandwich with chicken, egg and coleslaw.', prep_time_mins: 6, price: 270, is_available: true }
          ]
        },
        orders: [
          {
            order_id: 1031,
            student_name: 'Adina Naveed',
            cafeteria_id: 1,
            cafeteria_name: 'Tapal Cafeteria',
            pickup_time: 'Yesterday 1:10 PM',
            estimated_ready: '1:08 PM',
            cooking_starts: '12:58 PM',
            total_amount: 420,
            status: 'collected',
            items: [
              { item_id: 102, name: 'Chicken Karahi', qty: 1, price: 320 },
              { item_id: 104, name: 'Masala Fries', qty: 1, price: 100 }
            ]
          },
          {
            order_id: 1027,
            student_name: 'Adina Naveed',
            cafeteria_id: 2,
            cafeteria_name: 'Gritto',
            pickup_time: 'Yesterday 11:20 AM',
            estimated_ready: '11:18 AM',
            cooking_starts: '11:10 AM',
            total_amount: 410,
            status: 'collected',
            items: [
              { item_id: 202, name: 'Grilled Panini', qty: 1, price: 290 },
              { item_id: 204, name: 'Peach Iced Tea', qty: 1, price: 120 }
            ]
          }
        ],
        transactions: [
          { title: 'Voucher redeemed', amount: 1000, date: 'Today', balance_after: 850 },
          { title: 'Order #1031', amount: -420, date: 'Yesterday', balance_after: 410 },
          { title: 'Order #1027', amount: -650, date: 'Yesterday', balance_after: 830 }
        ],
        vouchers: [
          { code: 'RB-7K4M-9QX2', amount: 500, status: 'Unused', redeemed_by: '—', date: '—' },
          { code: 'RB-5T7C-4NBE', amount: 1000, status: 'Unused', redeemed_by: '—', date: '—' },
          { code: 'RB-3F8N-2LTD', amount: 1000, status: 'Redeemed', redeemed_by: 'Adina Naveed', date: 'Today 12:30 PM' }
        ],
        staff: [
          { id: 1, name: 'Bilal', email: 'bilal@university.edu', cafeteria: 'Tapal Cafeteria', active: true },
          { id: 2, name: 'Hina', email: 'hina@university.edu', cafeteria: 'Gritto', active: true },
          { id: 3, name: 'Sana', email: 'sana@university.edu', cafeteria: 'Sky Dhaba', active: true }
        ]
      };
      localStorage.setItem('readyby_state', JSON.stringify(defaultState));
      localStorage.setItem('readyby_initialized', 'true');
    }
  },
  getState() {
    this.init();
    return JSON.parse(localStorage.getItem('readyby_state'));
  },
  saveState(state) {
    localStorage.setItem('readyby_state', JSON.stringify(state));
  },
  syncHeader() {
    const state = this.getState();
    const balEl = document.getElementById('headerBalance');
    const nameEl = document.getElementById('headerUserName');
    if (balEl) balEl.textContent = `Balance: Rs ${state.user.balance}`;
    if (nameEl) nameEl.textContent = state.user.full_name.split(' ')[0];
  }
};
ReadyByStore.init();
