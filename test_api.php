<?php
// Simple test script to verify API functionality
// Save this as test_api.php in your demiren folder

include "api/connection.php";

echo "<h2>API Test Results</h2>";

// Test 1: Database Connection
echo "<h3>1. Database Connection Test</h3>";
try {
    if ($conn) {
        echo "✅ Database connection successful<br>";
    } else {
        echo "❌ Database connection failed<br>";
    }
} catch (Exception $e) {
    echo "❌ Database error: " . $e->getMessage() . "<br>";
}

// Test 2: Check if bookings exist
echo "<h3>2. Bookings Data Test</h3>";
try {
    $stmt = $conn->prepare("SELECT COUNT(*) as count FROM tbl_booking");
    $stmt->execute();
    $count = $stmt->fetchColumn();
    echo "📊 Total bookings: " . $count . "<br>";
    
    if ($count > 0) {
        echo "✅ Bookings data available<br>";
        
        // Show sample booking
        $stmt = $conn->prepare("SELECT booking_id, reference_no FROM tbl_booking LIMIT 1");
        $stmt->execute();
        $booking = $stmt->fetch(PDO::FETCH_ASSOC);
        echo "📋 Sample booking: ID " . $booking['booking_id'] . ", Ref: " . $booking['reference_no'] . "<br>";
    } else {
        echo "⚠️ No bookings found - you may need to create some test data<br>";
    }
} catch (Exception $e) {
    echo "❌ Error checking bookings: " . $e->getMessage() . "<br>";
}

// Test 3: Check billing records
echo "<h3>3. Billing Records Test</h3>";
try {
    $stmt = $conn->prepare("SELECT COUNT(*) as count FROM tbl_billing");
    $stmt->execute();
    $count = $stmt->fetchColumn();
    echo "📊 Total billing records: " . $count . "<br>";
    
    if ($count > 0) {
        echo "✅ Billing records available<br>";
    } else {
        echo "⚠️ No billing records found - system will create them automatically<br>";
    }
} catch (Exception $e) {
    echo "❌ Error checking billing: " . $e->getMessage() . "<br>";
}

// Test 4: Check room types
echo "<h3>4. Room Types Test</h3>";
try {
    $stmt = $conn->prepare("SELECT COUNT(*) as count FROM tbl_roomtype");
    $stmt->execute();
    $count = $stmt->fetchColumn();
    echo "📊 Total room types: " . $count . "<br>";
    
    if ($count > 0) {
        echo "✅ Room types available<br>";
    } else {
        echo "⚠️ No room types found<br>";
    }
} catch (Exception $e) {
    echo "❌ Error checking room types: " . $e->getMessage() . "<br>";
}

// Test 5: Check charges master
echo "<h3>5. Charges Master Test</h3>";
try {
    $stmt = $conn->prepare("SELECT COUNT(*) as count FROM tbl_charges_master");
    $stmt->execute();
    $count = $stmt->fetchColumn();
    echo "📊 Total charges: " . $count . "<br>";
    
    if ($count > 0) {
        echo "✅ Charges available<br>";
    } else {
        echo "⚠️ No charges found<br>";
    }
} catch (Exception $e) {
    echo "❌ Error checking charges: " . $e->getMessage() . "<br>";
}

echo "<h3>6. API Endpoint Test</h3>";
echo "🔗 Test the API endpoint: <a href='api/transactions.php' target='_blank'>api/transactions.php</a><br>";
echo "📝 Expected response: 'Invalid Operation' (this is normal)<br>";

echo "<hr>";
echo "<h3>Next Steps:</h3>";
echo "<ol>";
echo "<li>If all tests pass, your API should work correctly</li>";
echo "<li>If you see errors, check your database configuration</li>";
echo "<li>Make sure XAMPP is running and the database is accessible</li>";
echo "<li>Test the frontend by clicking the 'Test API' button</li>";
echo "</ol>";

?>
