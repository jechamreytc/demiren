# 🔧 Debugging Guide: Create Invoice Button Not Working

## Quick Debugging Steps

### 1. **Check Browser Console**
1. Open your browser (Chrome/Firefox/Edge)
2. Press `F12` to open Developer Tools
3. Click on the **Console** tab
4. Refresh the page and look for any error messages
5. Try clicking the "Create Invoice" button and watch for console logs

### 2. **Test API Connection**
1. Navigate to `/APITest` in your app (or click "API Test" in navigation)
2. Click "Test API Connection" button
3. Check if you get a successful response or error

### 3. **Check XAMPP Status**
1. Make sure XAMPP is running
2. Check if Apache and MySQL are both started
3. Visit `http://localhost/demiren/test_api.php` to test database connection

### 4. **Verify Database Data**
1. Open phpMyAdmin (`http://localhost/phpmyadmin`)
2. Select `demiren_db` database
3. Check if you have data in these tables:
   - `tbl_booking` (should have some bookings)
   - `tbl_billing` (may be empty initially)
   - `tbl_roomtype` (should have room types)
   - `tbl_charges_master` (should have some charges)

## Common Issues & Solutions

### Issue 1: "No bookings found"
**Solution**: Create some test bookings first
```sql
-- Run this in phpMyAdmin to create test data
INSERT INTO tbl_booking (customers_id, guests_amnt, booking_totalAmount, reference_no, booking_checkin_dateandtime, booking_checkout_dateandtime, booking_created_at) 
VALUES (1, 2, 2000, 'TEST001', '2025-01-01 14:00:00', '2025-01-03 12:00:00', NOW());
```

### Issue 2: "API connection failed"
**Solutions**:
- Check if XAMPP is running
- Verify URL is correct: `http://localhost/demiren/api/`
- Check if `transactions.php` file exists in `/api/` folder

### Issue 3: "Button click not working"
**Solutions**:
- Check browser console for JavaScript errors
- Verify React components are loading properly
- Check if toast notifications are working

### Issue 4: "Database connection failed"
**Solutions**:
- Check MySQL is running in XAMPP
- Verify database credentials in `connection.php`
- Check if `demiren_db` database exists

## Debug Console Commands

Open browser console and run these commands:

```javascript
// Check if API URL is set correctly
console.log('API URL:', localStorage.getItem('url'));

// Test API manually
fetch('http://localhost/demiren/api/transactions.php', {
  method: 'POST',
  body: new FormData().append('operation', 'getBookingsWithBillingStatus')
})
.then(response => response.text())
.then(data => console.log('API Response:', data))
.catch(error => console.error('API Error:', error));
```

## Expected Behavior

When working correctly, you should see:

1. **Page loads**: Bookings table appears with data
2. **Button click**: Console shows "Button clicked for booking: ..."
3. **API calls**: Console shows API requests and responses
4. **Toast messages**: Success/error notifications appear
5. **Modal opens**: Invoice creation modal appears (if billing exists)

## Still Not Working?

If none of the above helps:

1. **Check file permissions**: Make sure PHP files are readable
2. **Check PHP errors**: Look in XAMPP error logs
3. **Try different browser**: Test in incognito/private mode
4. **Restart XAMPP**: Stop and start Apache/MySQL
5. **Check firewall**: Make sure localhost is not blocked

---

**Need more help?** Check the browser console for specific error messages and share them for further assistance.
