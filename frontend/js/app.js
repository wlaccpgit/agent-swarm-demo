const API_BASE_URL = 'http://localhost:8080/api/auth';

// 显示登录表单
function showLogin() {
    document.getElementById('login-form').classList.remove('hidden');
    document.getElementById('register-form').classList.add('hidden');
    document.getElementById('login-tab').classList.add('active');
    document.getElementById('register-tab').classList.remove('active');
    document.getElementById('auth-subtitle').textContent = '登录到您的账户';
}

// 显示注册表单
function showRegister() {
    document.getElementById('login-form').classList.add('hidden');
    document.getElementById('register-form').classList.remove('hidden');
    document.getElementById('login-tab').classList.remove('active');
    document.getElementById('register-tab').classList.add('active');
    document.getElementById('auth-subtitle').textContent = '创建新账户';
}

// 获取存储的 token
function getToken() {
    return localStorage.getItem('token');
}

// 保存 token
function setToken(token) {
    localStorage.setItem('token', token);
}

// 清除 token
function removeToken() {
    localStorage.removeItem('token');
}

// 显示消息
function showMessage(elementId, message, isError = false) {
    const element = document.getElementById(elementId);
    element.textContent = message;
    element.className = 'message ' + (isError ? 'error' : 'success');
    element.style.display = 'block';
    
    // 3秒后自动隐藏
    setTimeout(() => {
        element.style.display = 'none';
    }, 3000);
}

// 注册
async function register(username, email, password) {
    try {
        const response = await fetch(`${API_BASE_URL}/register`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({ username, email, password })
        });

        const data = await response.json();

        if (response.ok) {
            setToken(data.token);
            window.location.href = 'dashboard.html';
        } else {
            showMessage('register-message', data.message || '注册失败', true);
        }
    } catch (error) {
        showMessage('register-message', '网络错误，请稍后重试', true);
    }
}

// 登录
async function login(username, password) {
    try {
        const response = await fetch(`${API_BASE_URL}/login`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({ username, password })
        });

        const data = await response.json();

        if (response.ok) {
            setToken(data.token);
            window.location.href = 'dashboard.html';
        } else {
            showMessage('login-message', data.message || '登录失败', true);
        }
    } catch (error) {
        showMessage('login-message', '网络错误，请稍后重试', true);
    }
}

// 获取当前用户信息
async function getCurrentUser() {
    const token = getToken();
    if (!token) {
        window.location.href = 'login.html';
        return;
    }

    try {
        const response = await fetch(`${API_BASE_URL}/me`, {
            method: 'GET',
            headers: {
                'Authorization': `Bearer ${token}`
            }
        });

        if (response.ok) {
            const user = await response.json();
            document.getElementById('username-display').textContent = user.username;
            document.getElementById('email-display').textContent = user.email;
            document.getElementById('created-display').textContent = new Date(user.createdAt).toLocaleString('zh-CN');
        } else {
            removeToken();
            window.location.href = 'login.html';
        }
    } catch (error) {
        showMessage('dashboard-message', '获取用户信息失败', true);
    }
}

// 登出
function logout() {
    removeToken();
    window.location.href = 'login.html';
}

// 表单提交处理
document.addEventListener('DOMContentLoaded', function() {
    // 登录表单
    const loginForm = document.getElementById('login-form');
    if (loginForm) {
        loginForm.addEventListener('submit', function(e) {
            e.preventDefault();
            const username = document.getElementById('login-username').value;
            const password = document.getElementById('login-password').value;
            login(username, password);
        });
    }

    // 注册表单
    const registerForm = document.getElementById('register-form');
    if (registerForm) {
        registerForm.addEventListener('submit', function(e) {
            e.preventDefault();
            const username = document.getElementById('register-username').value;
            const email = document.getElementById('register-email').value;
            const password = document.getElementById('register-password').value;
            const confirmPassword = document.getElementById('register-confirm').value;

            if (password !== confirmPassword) {
                showMessage('register-message', '两次输入的密码不一致', true);
                return;
            }

            if (password.length < 6) {
                showMessage('register-message', '密码长度至少6位', true);
                return;
            }

            register(username, email, password);
        });
    }
});
