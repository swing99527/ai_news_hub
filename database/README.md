## Supabase 部署步骤（数据库 + RLS）

1) 导入基础 Schema（可直接使用本仓库的 `schema.sql`）
- 在 Supabase SQL Editor 执行 `schema.sql`，这会创建：
  - `articles`、`user_interactions` 等核心表
  - 视图 `published_articles`
  - 索引、触发器、示例配置/数据

2) 启用 RLS 并设置策略
- 在 Supabase SQL Editor 执行 `rls_policies.sql`，这将：
  - 开启 `articles` / `user_interactions` 的 RLS
  - 允许匿名用户匿名只读 `articles` 中 `status='approved'` 的数据（供 `published_articles` 视图使用）
  - 允许匿名用户向 `user_interactions` 插入交互记录（不可读取或修改）

3) 可选：限制服务端写入
- 将 n8n 使用的数据库凭据设置为 service_role，前端使用 anon 密钥。
- 服务端（n8n）负责将文章 `status` 从 `pending` 更新为 `approved`。

4) 验证
- 使用 Supabase Table Editor 或 SQL 检查：
  - 视图 `published_articles` 是否能返回数据（需存在 `approved` 文章）
  - `user_interactions` 是否可匿名插入（从前端运行后应看到新增记录）



