# 任务: 实现用户登录功能

## 已有结构

项目已有 Spring Boot 后端基础结构在 backend/ 目录：
- backend/pom.xml - Maven 配置 (已包含 Spring Boot 3.2, Spring Security, JWT, H2)
- backend/src/main/java/com/demo/saas/DemoSaasApplication.java - 主类
- backend/src/main/java/com/demo/saas/model/User.java - 用户实体
- backend/src/main/resources/application.yml - 配置文件

## 需要实现

### 后端 (Spring Boot Java)

在 backend/src/main/java/com/demo/saas/ 下创建：

1. **controller/AuthController.java** - 认证控制器
   ```java
   @RestController
   @RequestMapping("/api/auth")
   public class AuthController {
       POST /register - 用户注册
       POST /login - 用户登录
       GET /me - 获取当前用户信息 (需要认证)
   }
   ```

2. **service/AuthService.java** - 认证服务
   - register(RegisterRequest) - 用户注册，密码使用 BCrypt 加密
   - login(LoginRequest) - 验证凭据，生成 JWT token
   - getCurrentUser() - 从 security context 获取当前用户

3. **repository/UserRepository.java** - 用户数据访问
   ```java
   Optional<User> findByUsername(String username);
   Optional<User> findByEmail(String email);
   boolean existsByUsername(String username);
   boolean existsByEmail(String email);
   ```

4. **dto/** - 数据传输对象
   - RegisterRequest.java (username, email, password)
   - LoginRequest.java (username, password)
   - AuthResponse.java (token, type="Bearer", user info)
   - UserResponse.java (id, username, email, createdAt)

5. **config/SecurityConfig.java** - Spring Security 配置
   - 配置 BCrypt 密码编码器
   - 配置 JWT 认证过滤器
   - 放行 /api/auth/** 端点

6. **security/JwtAuthenticationFilter.java** - JWT 认证过滤器
   - 从 Authorization header 提取 token
   - 验证 token 并设置 SecurityContext

7. **security/JwtUtils.java** - JWT 工具类
   - generateToken(username) - 生成 JWT
   - validateToken(token) - 验证 JWT
   - extractUsername(token) - 提取用户名

### 前端 (HTML/CSS/JS)

在 frontend/ 目录下创建：

1. **login.html** - 登录/注册页面
   - 现代简洁的设计
   - 登录表单 (用户名, 密码)
   - 注册表单 (用户名, 邮箱, 密码, 确认密码)
   - 登录/注册切换
   - 登录成功后跳转到 dashboard.html

2. **dashboard.html** - 用户仪表板 (登录后)
   - 显示欢迎信息
   - 显示用户信息
   - 登出按钮

3. **js/app.js** - 前端逻辑
   - login(username, password) - 调用登录 API
   - register(username, email, password) - 调用注册 API
   - getCurrentUser() - 获取当前用户信息
   - logout() - 清除 token 并跳转
   - token 存储在 localStorage

4. **css/style.css** - 样式
   - 居中的登录卡片
   - 现代化的输入框样式
   - 按钮样式
   - 错误/成功提示样式
   - 响应式设计

## API 端点

```
POST /api/auth/register
Body: { "username": "string", "email": "string", "password": "string" }
Response: { "token": "jwt", "type": "Bearer", "user": {...} }

POST /api/auth/login
Body: { "username": "string", "password": "string" }
Response: { "token": "jwt", "type": "Bearer", "user": {...} }

GET /api/auth/me
Header: Authorization: Bearer <token>
Response: { "id": 1, "username": "...", "email": "...", "createdAt": "..." }
```

## 技术要求

- Spring Boot 3.2.x
- Spring Security 6.x
- JWT (jjwt 0.12.3)
- BCrypt 密码加密
- H2 内存数据库
- 前端使用 fetch API
- 响应式 CSS

## 测试

确保应用可以：
1. 启动 (mvn spring-boot:run)
2. 注册新用户
3. 使用注册的用户登录
4. 使用 token 访问受保护的端点

完成后：
1. 提交代码 (git add . && git commit -m "feat: implement user authentication")
2. 推送分支 (git push -u origin feat-user-login-20260310-151046)
3. 创建 PR (gh pr create --fill)
