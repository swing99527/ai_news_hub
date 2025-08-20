-- AI新闻聚合系统数据库架构

-- 1. 文章表 (核心表)
CREATE TABLE articles (
    id SERIAL PRIMARY KEY,
    title VARCHAR(500) NOT NULL,
    description TEXT,
    content TEXT,
    url VARCHAR(1000) UNIQUE NOT NULL,
    published_at TIMESTAMP,
    source VARCHAR(100),
    author VARCHAR(200),
    image_url VARCHAR(1000),
    
    -- AI分析结果字段
    category VARCHAR(50) DEFAULT 'uncategorized', -- tech/research/business/product/opinion
    ai_summary TEXT,
    sentiment VARCHAR(20) DEFAULT 'neutral', -- positive/negative/neutral
    importance_score INTEGER DEFAULT 5, -- 1-10
    quality_score INTEGER DEFAULT 50, -- 0-100
    difficulty VARCHAR(20) DEFAULT 'intermediate', -- beginner/intermediate/advanced
    
    -- 标签和分类
    topics TEXT[], -- AI主题标签数组
    companies TEXT[], -- 相关公司
    technologies TEXT[], -- 涉及技术
    tags TEXT[], -- 通用标签
    
    -- 状态管理
    status VARCHAR(20) DEFAULT 'pending', -- pending/approved/rejected/deleted
    
    -- 元数据
    raw_data JSONB, -- 原始抓取数据
    ai_analysis JSONB, -- AI分析的完整结果
    
    -- 统计字段
    view_count INTEGER DEFAULT 0,
    like_count INTEGER DEFAULT 0,
    share_count INTEGER DEFAULT 0,
    
    -- 时间戳
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    processed_at TIMESTAMP
);

-- 2. 系统统计表
CREATE TABLE system_statistics (
    id SERIAL PRIMARY KEY,
    date DATE UNIQUE DEFAULT CURRENT_DATE,
    
    -- 文章统计
    total_articles INTEGER DEFAULT 0,
    today_articles INTEGER DEFAULT 0,
    week_articles INTEGER DEFAULT 0,
    approved_count INTEGER DEFAULT 0,
    pending_count INTEGER DEFAULT 0,
    rejected_count INTEGER DEFAULT 0,
    
    -- 质量统计
    avg_quality_score DECIMAL(5,2) DEFAULT 0,
    high_quality_count INTEGER DEFAULT 0, -- 质量分数 >= 80
    low_quality_count INTEGER DEFAULT 0,  -- 质量分数 < 50
    
    -- 分类统计 (JSON格式)
    category_stats JSONB DEFAULT '{}',
    source_stats JSONB DEFAULT '{}',
    technology_stats JSONB DEFAULT '{}',
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 3. 数据源配置表
CREATE TABLE news_sources (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    type VARCHAR(50) NOT NULL, -- rss/api/scraper
    url VARCHAR(500) NOT NULL,
    is_active BOOLEAN DEFAULT true,
    
    -- RSS特定配置
    rss_url VARCHAR(500),
    
    -- API特定配置  
    api_endpoint VARCHAR(500),
    api_key_name VARCHAR(100),
    api_params JSONB DEFAULT '{}',
    
    -- 爬虫配置
    scraper_config JSONB DEFAULT '{}',
    
    -- 质量控制
    reliability_score INTEGER DEFAULT 50, -- 0-100
    last_successful_fetch TIMESTAMP,
    consecutive_failures INTEGER DEFAULT 0,
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 4. 抓取日志表
CREATE TABLE fetch_logs (
    id SERIAL PRIMARY KEY,
    source_id INTEGER REFERENCES news_sources(id),
    
    -- 抓取信息
    fetch_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(20) NOT NULL, -- success/failure/partial
    articles_found INTEGER DEFAULT 0,
    articles_new INTEGER DEFAULT 0,
    articles_duplicate INTEGER DEFAULT 0,
    
    -- 错误信息
    error_message TEXT,
    response_time_ms INTEGER,
    
    -- N8N执行信息
    execution_id VARCHAR(100),
    workflow_name VARCHAR(100),
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 5. 用户行为分析表 (为个性化推荐准备)
CREATE TABLE user_interactions (
    id SERIAL PRIMARY KEY,
    session_id VARCHAR(100),
    article_id INTEGER REFERENCES articles(id),
    
    -- 行为类型
    action_type VARCHAR(50) NOT NULL, -- view/click/share/like/search
    
    -- 行为数据
    action_data JSONB DEFAULT '{}',
    referrer VARCHAR(500),
    user_agent TEXT,
    ip_address INET,
    
    -- 地理位置
    country VARCHAR(50),
    city VARCHAR(100),
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 6. 搜索查询日志表
CREATE TABLE search_queries (
    id SERIAL PRIMARY KEY,
    query_text VARCHAR(500) NOT NULL,
    results_count INTEGER DEFAULT 0,
    session_id VARCHAR(100),
    
    -- 搜索过滤器
    category_filter VARCHAR(50),
    date_filter VARCHAR(50),
    source_filter VARCHAR(100),
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 7. 内容去重映射表
CREATE TABLE content_duplicates (
    id SERIAL PRIMARY KEY,
    article_id INTEGER REFERENCES articles(id),
    duplicate_of INTEGER REFERENCES articles(id),
    similarity_score DECIMAL(3,2), -- 0.00-1.00
    detection_method VARCHAR(50), -- title_similarity/content_hash/url_similar
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 8. 系统配置表
CREATE TABLE system_config (
    id SERIAL PRIMARY KEY,
    config_key VARCHAR(100) UNIQUE NOT NULL,
    config_value TEXT,
    data_type VARCHAR(20) DEFAULT 'string', -- string/integer/boolean/json
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 创建索引以优化查询性能
-- 文章表索引
CREATE INDEX idx_articles_status ON articles(status);
CREATE INDEX idx_articles_published_at ON articles(published_at DESC);
CREATE INDEX idx_articles_category ON articles(category);
CREATE INDEX idx_articles_quality_score ON articles(quality_score DESC);
CREATE INDEX idx_articles_created_at ON articles(created_at DESC);
CREATE INDEX idx_articles_source ON articles(source);
CREATE INDEX idx_articles_url_hash ON articles USING hash(url);

-- 全文搜索索引
CREATE INDEX idx_articles_title_search ON articles USING gin(to_tsvector('english', title));
CREATE INDEX idx_articles_description_search ON articles USING gin(to_tsvector('english', description));
CREATE INDEX idx_articles_content_search ON articles USING gin(to_tsvector('english', content));

-- 复合索引
CREATE INDEX idx_articles_status_created ON articles(status, created_at DESC);
CREATE INDEX idx_articles_category_quality ON articles(category, quality_score DESC);

-- 其他表索引
CREATE INDEX idx_fetch_logs_source_time ON fetch_logs(source_id, fetch_time DESC);
CREATE INDEX idx_user_interactions_article ON user_interactions(article_id);
CREATE INDEX idx_user_interactions_session ON user_interactions(session_id);
CREATE INDEX idx_search_queries_created ON search_queries(created_at DESC);

-- 启用相似度扩展 (用于重复检测)
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- 创建视图以简化常用查询
-- 1. 已发布文章视图
CREATE VIEW published_articles AS
SELECT 
    id, title, description, url, published_at, source, author, image_url,
    category, ai_summary, sentiment, importance_score, quality_score,
    topics, companies, technologies, view_count, created_at
FROM articles 
WHERE status = 'approved' 
ORDER BY published_at DESC;

-- 2. 热门文章视图 (高质量 + 近期)
CREATE VIEW trending_articles AS
SELECT 
    a.*, 
    (quality_score * 0.6 + importance_score * 10 * 0.4) as trending_score
FROM articles a
WHERE 
    status = 'approved' 
    AND published_at > NOW() - INTERVAL '7 days'
    AND quality_score >= 70
ORDER BY trending_score DESC;

-- 3. 分类统计视图
CREATE VIEW category_statistics AS
SELECT 
    category,
    COUNT(*) as total_count,
    COUNT(CASE WHEN created_at > NOW() - INTERVAL '24 hours' THEN 1 END) as today_count,
    COUNT(CASE WHEN created_at > NOW() - INTERVAL '7 days' THEN 1 END) as week_count,
    AVG(quality_score) as avg_quality_score,
    MAX(created_at) as latest_article
FROM articles 
WHERE status = 'approved'
GROUP BY category
ORDER BY total_count DESC;

-- 4. 来源统计视图
CREATE VIEW source_statistics AS
SELECT 
    source,
    COUNT(*) as article_count,
    AVG(quality_score) as avg_quality,
    COUNT(CASE WHEN created_at > NOW() - INTERVAL '24 hours' THEN 1 END) as today_count,
    MAX(created_at) as latest_article,
    MIN(created_at) as first_article
FROM articles 
WHERE status = 'approved' AND source IS NOT NULL
GROUP BY source
ORDER BY article_count DESC;

-- 创建触发器自动更新统计数据
CREATE OR REPLACE FUNCTION update_article_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER articles_update_timestamp 
    BEFORE UPDATE ON articles 
    FOR EACH ROW EXECUTE FUNCTION update_article_timestamp();

-- 插入初始配置数据
INSERT INTO system_config (config_key, config_value, data_type, description) VALUES
('max_articles_per_source_per_hour', '50', 'integer', '每个来源每小时最大文章数'),
('min_quality_score_for_approval', '60', 'integer', '自动批准的最低质量分数'),
('duplicate_similarity_threshold', '0.8', 'string', '重复检测相似度阈值'),
('auto_cleanup_days', '90', 'integer', '自动清理已删除文章的天数'),
('hot_article_quality_threshold', '85', 'integer', '热门文章质量分数阈值'),
('search_results_per_page', '20', 'integer', '搜索结果每页显示数量');

-- 插入默认新闻源配置
INSERT INTO news_sources (name, type, url, rss_url, reliability_score) VALUES
('TechCrunch AI', 'rss', 'https://techcrunch.com/category/artificial-intelligence/', 'https://techcrunch.com/category/artificial-intelligence/feed/', 90),
('VentureBeat AI', 'rss', 'https://venturebeat.com/ai/', 'https://venturebeat.com/ai/feed/', 85),
('MIT Technology Review', 'rss', 'https://www.technologyreview.com/', 'https://www.technologyreview.com/feed/', 95),
('The Guardian Tech', 'api', 'https://www.theguardian.com/technology', '', 80),
('Ars Technica', 'rss', 'https://arstechnica.com/', 'https://feeds.arstechnica.com/arstechnica/index', 85),
('Wired AI', 'rss', 'https://www.wired.com/tag/artificial-intelligence/', 'https://www.wired.com/feed/tag/ai/latest/rss', 80),
('AI News', 'rss', 'https://artificialintelligence-news.com/', 'https://artificialintelligence-news.com/feed/', 75);

-- 创建存储过程用于常用操作
-- 1. 获取推荐文章的存储过程
CREATE OR REPLACE FUNCTION get_recommended_articles(
    p_limit INTEGER DEFAULT 10,
    p_category VARCHAR DEFAULT NULL,
    p_min_quality INTEGER DEFAULT 60
)
RETURNS TABLE (
    id INTEGER,
    title VARCHAR,
    description TEXT,
    url VARCHAR,
    published_at TIMESTAMP,
    source VARCHAR,
    category VARCHAR,
    ai_summary TEXT,
    quality_score INTEGER,
    recommendation_score DECIMAL
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        a.id, a.title, a.description, a.url, a.published_at, a.source,
        a.category, a.ai_summary, a.quality_score,
        (
            a.quality_score * 0.4 + 
            a.importance_score * 10 * 0.3 +
            CASE 
                WHEN a.published_at > NOW() - INTERVAL '24 hours' THEN 20
                WHEN a.published_at > NOW() - INTERVAL '7 days' THEN 10
                ELSE 0 
            END * 0.3
        )::DECIMAL as recommendation_score
    FROM articles a
    WHERE 
        a.status = 'approved'
        AND a.quality_score >= p_min_quality
        AND (p_category IS NULL OR a.category = p_category)
    ORDER BY recommendation_score DESC
    LIMIT p_limit;
END;
$$ LANGUAGE plpgsql;

-- 2. 清理旧数据的存储过程
CREATE OR REPLACE FUNCTION cleanup_old_data()
RETURNS INTEGER AS $$
DECLARE
    deleted_count INTEGER := 0;
BEGIN
    -- 删除90天前标记为deleted的文章
    DELETE FROM articles 
    WHERE status = 'deleted' 
    AND updated_at < NOW() - INTERVAL '90 days';
    
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    
    -- 清理30天前的抓取日志
    DELETE FROM fetch_logs 
    WHERE created_at < NOW() - INTERVAL '30 days';
    
    -- 清理90天前的用户交互记录
    DELETE FROM user_interactions 
    WHERE created_at < NOW() - INTERVAL '90 days';
    
    -- 清理30天前的搜索查询
    DELETE FROM search_queries 
    WHERE created_at < NOW() - INTERVAL '30 days';
    
    RETURN deleted_count;
END;
$$ LANGUAGE plpgsql;