// Base URL for Laravel API
// NOTE: Change this IP to your machine's local IP address where Laravel is running!
// Example: http://192.168.1.5:8000
// const API_BASE_URL = 'http://192.168.1.100:8000';
const API_BASE_URL = 'http://127.0.0.1:8000';
// const API_BASE_URL = 'http://192.168.8.106/e-wallets/public';

document.addEventListener('DOMContentLoaded', () => {
    const grid = document.getElementById('doctors-grid');
    const modal = document.getElementById('booking-modal');
    const closeBtn = document.getElementById('close-modal');
    const bookingForm = document.getElementById('booking-form');
    const walletTypeSelect = document.getElementById('wallet-type');
    const walletCodeGroup = document.getElementById('wallet-code-group');
    const walletCodeInput = document.getElementById('wallet-code');
    const doctorSelect = document.getElementById('doctor-select');
    const statusBox = document.getElementById('submission-status');
    const submitBtn = document.getElementById('submit-btn');

    // OTP Modal elements
    const otpModal = document.getElementById('otp-modal');
    const closeOtpBtn = document.getElementById('close-otp-modal');
    const otpForm = document.getElementById('otp-form');
    const otpInput = document.getElementById('otp-input');
    const otpStatusBox = document.getElementById('otp-status');
    const otpSubmitBtn = document.getElementById('otp-submit-btn');

    let doctorsData = doctorsDataList || [];
    let currentWalletReferenceId = null;
    let currentBookingItems = [];

    // Render doctor cards directly to avoid CORS issues from file:// protocol
    renderDoctors(doctorsData);

    // Render doctor cards
    function renderDoctors(doctors) {
        grid.innerHTML = '';
        doctors.forEach(doc => {
            const card = document.createElement('div');
            card.className = 'card';
            card.innerHTML = `
                <img src="${doc.image}" alt="${doc.name}" class="doc-img">
                <h3 class="doc-name">${doc.name}</h3>
                <p class="doc-spec">${doc.specialty}</p>
                <div class="doc-price">${doc.price} ريال</div>
                <button class="btn book-btn" data-id="${doc.id}">اختر للحجز</button>
            `;
            grid.appendChild(card);
        });

        // Add event listeners to valid buttons
        document.querySelectorAll('.book-btn').forEach(btn => {
            btn.addEventListener('click', (e) => {
                const docId = parseInt(e.target.getAttribute('data-id'));
                openModal(docId);
            });
        });
    }

    // Modal Interaction
    function openModal(doctorId) {
        const doctor = doctorsData.find(d => d.id === doctorId);
        if (!doctor) return;

        // Reset form
        bookingForm.reset();
        hideStatus();
        walletCodeGroup.classList.add('hidden');
        walletCodeInput.removeAttribute('required');

        // Populate specific fields
        document.getElementById('doc-name').innerText = doctor.name;
        document.getElementById('btn-price-display').innerText = `(${doctor.price} ريال)`;
        document.getElementById('selected-doctor-price').value = doctor.price;

        // Populate doctor select options
        doctorSelect.innerHTML = `<option value="${doctor.name}" selected>${doctor.name} - ${doctor.specialty}</option>`;

        modal.classList.remove('hidden');
    }

    function closeModal() {
        modal.classList.add('hidden');
    }

    closeBtn.addEventListener('click', closeModal);
    modal.addEventListener('click', (e) => {
        if (e.target === modal) closeModal(); // click outside to close
    });

    function closeOtpModal() {
        otpModal.classList.add('hidden');
    }

    closeOtpBtn.addEventListener('click', closeOtpModal);
    otpModal.addEventListener('click', (e) => {
        if (e.target === otpModal) closeOtpModal();
    });

    // Wallet selection logic
    walletTypeSelect.addEventListener('change', (e) => {
        if (e.target.value === 'jaib') {
            walletCodeGroup.classList.remove('hidden');
            walletCodeInput.setAttribute('required', 'true');
        } else {
            walletCodeGroup.classList.add('hidden');
            walletCodeInput.removeAttribute('required');
        }
    });

    // Handle Form Submission
    bookingForm.addEventListener('submit', async (e) => {
        e.preventDefault();

        hideStatus();
        submitBtn.disabled = true;
        submitBtn.innerText = 'جاري المعالجة...';

        const payload = {
            wallet: walletTypeSelect.value,
            patient_name: document.getElementById('patient-name').value,
            phone: document.getElementById('phone').value,
            age: document.getElementById('age').value,
            doctor_name: doctorSelect.value,
            booking_price: document.getElementById('selected-doctor-price').value,
        };

        if (payload.wallet === 'jaib') {
            payload.code = walletCodeInput.value;
        }

        try {
            const response = await fetch(`${API_BASE_URL}/api/hospital/booking`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json'
                },
                body: JSON.stringify(payload)
            });

            const result = await response.json();

            if (response.ok && result.success) {
                if (payload.wallet === 'floosak') {
                    // Need OTP confirmation
                    currentWalletReferenceId = String(result.resonse.data.wallet_reference_id);
                    currentBookingItems = [
                        {
                            id: "tmp_" + Date.now(),
                            name: "Consultation with " + payload.doctor_name,
                            quantity: 1,
                            price: parseFloat(payload.booking_price)
                        }
                    ];

                    closeModal();
                    openOtpModal();
                } else {
                    showStatus(result.message || 'تم الحجز والدفع بنجاح!', 'success');
                    setTimeout(() => {
                        closeModal();
                    }, 3000); // Close after 3 seconds
                }
            } else {
                showStatus(result.message || 'حدث خطأ أثناء الدفع.', 'error');
            }
        } catch (error) {
            console.error('Submit error:', error);
            showStatus('حدث خطأ في الاتصال بالسيرفر. تأكد من تشغيل Laravel.', 'error');
        } finally {
            submitBtn.disabled = false;
            submitBtn.innerHTML = `تأكيد الحجز والدفع <span id="btn-price-display">(${payload.booking_price} ريال)</span>`;
        }
    });

    function openOtpModal() {
        otpForm.reset();
        hideOtpStatus();
        otpModal.classList.remove('hidden');
    }

    otpForm.addEventListener('submit', async (e) => {
        e.preventDefault();

        hideOtpStatus();
        otpSubmitBtn.disabled = true;
        otpSubmitBtn.innerText = 'جاري التحقق...';

        const otpPayload = {
            wallet_reference_id: currentWalletReferenceId,
            otp: otpInput.value,
            items: currentBookingItems
        };

        try {
            const response = await fetch(`${API_BASE_URL}/api/hospital/confirm-otp`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json'
                },
                body: JSON.stringify(otpPayload)
            });


            const result = await response.json();
            console.log(response.json());
            if (response.ok && result.success) {
                showOtpStatus('تم تأكيد الدفع والحجز بنجاح!', 'success');
                setTimeout(() => {
                    closeOtpModal();
                }, 3000);
            } else {
                showOtpStatus(result.message || 'رمز التحقق غير صحيح.', 'error');
            }
        } catch (error) {
            console.error('OTP Submit error:', error);
            showOtpStatus('حدث خطأ في الاتصال.', 'error');
        } finally {
            otpSubmitBtn.disabled = false;
            otpSubmitBtn.innerText = 'تأكيد الرمز';
        }
    });

    function showStatus(msg, type) {
        statusBox.className = `status-message ${type}`;
        statusBox.innerText = msg;
        statusBox.classList.remove('hidden');
    }

    function hideStatus() {
        statusBox.classList.add('hidden');
    }

    function showOtpStatus(msg, type) {
        otpStatusBox.className = `status-message ${type}`;
        otpStatusBox.innerText = msg;
        otpStatusBox.classList.remove('hidden');
    }

    function hideOtpStatus() {
        otpStatusBox.classList.add('hidden');
    }
});
