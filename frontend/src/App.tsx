import { useEffect, useMemo, useRef, useState } from 'react'
import './App.css'
import { supabase } from './lib/supabaseClient'

type Nullable<T> = T | null

type Article = {
  id: number
  title: string
  description: Nullable<string>
  url: string
  published_at: Nullable<string>
  source: Nullable<string>
  author: Nullable<string>
  image_url: Nullable<string>
  category: Nullable<string>
  ai_summary: Nullable<string>
  sentiment: Nullable<string>
  importance_score: Nullable<number>
  quality_score: Nullable<number>
  topics: Nullable<string[]>
  companies: Nullable<string[]>
  technologies: Nullable<string[]>
  view_count: Nullable<number>
  created_at: string
}

const DEFAULT_PAGE_SIZE = 50
const MIN_QUALITY_SCORE_DEFAULT = 70

function getOrCreateSessionId(): string {
  const existing = localStorage.getItem('session_id')
  if (existing) return existing
  const generated = (typeof crypto !== 'undefined' && 'randomUUID' in crypto)
    ? crypto.randomUUID()
    : `${Date.now()}-${Math.random().toString(36).slice(2)}`
  localStorage.setItem('session_id', generated)
  return generated
}

function App() {
  const [articles, setArticles] = useState<Article[]>([])
  const [isLoading, setIsLoading] = useState<boolean>(false)
  const [loadError, setLoadError] = useState<Nullable<string>>(null)
  const [searchText, setSearchText] = useState<string>('')
  const sessionIdRef = useRef<string>('')

  useEffect(() => {
    sessionIdRef.current = getOrCreateSessionId()
  }, [])

  useEffect(() => {
    let isMounted = true
    async function loadInitial() {
      setIsLoading(true)
      setLoadError(null)
      try {
        // Read from view to respect approval/status filtering on backend
        const query = supabase
          .from('published_articles')
          .select('*')
          .order('published_at', { ascending: false })
          .limit(DEFAULT_PAGE_SIZE)

        const { data, error } = await query
        if (error) throw error
        if (!isMounted) return
        setArticles((data as unknown as Article[]) ?? [])
      } catch (err: any) {
        setLoadError(err?.message ?? 'Failed to load articles')
      } finally {
        if (isMounted) setIsLoading(false)
      }
    }
    loadInitial()
    return () => {
      isMounted = false
    }
  }, [])

  useEffect(() => {
    // Subscribe to article inserts; filter in client to approved only
    const channel = supabase
      .channel('realtime-articles')
      .on(
        'postgres_changes',
        { event: 'INSERT', schema: 'public', table: 'articles' },
        (payload: any) => {
          const newRow = payload?.new
          if (!newRow) return
          if (newRow.status !== 'approved') return
          const projected: Article = {
            id: newRow.id,
            title: newRow.title,
            description: newRow.description,
            url: newRow.url,
            published_at: newRow.published_at,
            source: newRow.source,
            author: newRow.author,
            image_url: newRow.image_url,
            category: newRow.category,
            ai_summary: newRow.ai_summary,
            sentiment: newRow.sentiment,
            importance_score: newRow.importance_score,
            quality_score: newRow.quality_score,
            topics: newRow.topics,
            companies: newRow.companies,
            technologies: newRow.technologies,
            view_count: newRow.view_count,
            created_at: newRow.created_at,
          }
          setArticles(prev => {
            const exists = prev.some(a => a.id === projected.id)
            const updated = exists ? prev : [projected, ...prev]
            return updated.slice(0, DEFAULT_PAGE_SIZE)
          })
        }
      )
      .subscribe()

    return () => {
      supabase.removeChannel(channel)
    }
  }, [])

  const filteredArticles = useMemo(() => {
    const normalizedSearch = searchText.trim().toLowerCase()
    return articles.filter(a => {
      const matchesQuality = (a.quality_score ?? 0) >= MIN_QUALITY_SCORE_DEFAULT
      
      // Search filter
      const matchesSearch = normalizedSearch
        ? (
            (a.title ?? '').toLowerCase().includes(normalizedSearch) ||
            (a.description ?? '').toLowerCase().includes(normalizedSearch) ||
            (a.ai_summary ?? '').toLowerCase().includes(normalizedSearch)
          )
        : true
      
      return matchesQuality && matchesSearch
    })
  }, [articles, searchText])



  async function recordInteraction(articleId: number, actionType: 'view' | 'click' | 'like' | 'share' | 'search', actionData?: Record<string, unknown>) {
    try {
      await supabase.from('user_interactions').insert({
        session_id: sessionIdRef.current,
        article_id: articleId,
        action_type: actionType,
        action_data: actionData ?? {},
      })
    } catch (e) {
      // Non-blocking, ignore
    }
  }

  function StoryBlock({ article }: { article: Article }) {
    const timeAgo = article.published_at ? getTimeAgo(new Date(article.published_at)) : ''
    
    return (
      <div className="story-block">
        {/* Timestamp */}
        <div className="timestamp">{timeAgo}</div>
        
        {/* Main Headline with Source */}
        <div className="headline">
          <a 
            href={article.url} 
            target="_blank" 
            rel="noreferrer"
            onClick={() => recordInteraction(article.id, 'click')}
          >
            {article.title}
          </a>{' '}
          <span className="source">
            (<a href={article.url} target="_blank" rel="noreferrer">{article.source || 'Unknown'}</a>)
          </span>
        </div>

        {/* Excerpt/Summary */}
        {article.ai_summary && (
          <div className="excerpt">
            {article.ai_summary}
          </div>
        )}

        {/* More: links (simulated clustered coverage) */}
        <div className="more-links">
          <span className="more-label">More:</span>{' '}
          <a href={article.url} target="_blank" rel="noreferrer">Original source</a>
          {article.companies && article.companies.length > 0 && (
            <>
              {', '}
              <a href="#" onClick={(e) => {e.preventDefault(); alert('Company coverage coming soon')}}>
                {article.companies[0]} analysis
              </a>
            </>
          )}
          {article.topics && article.topics.length > 0 && (
            <>
              {', '}
              <a href="#" onClick={(e) => {e.preventDefault(); alert('Topic coverage coming soon')}}>
                Related {article.topics[0]} news
              </a>
            </>
          )}
        </div>

        {/* Discussion: links (simulated social discussion) */}
        <div className="discussion-links">
          <span className="discussion-label">Discussion:</span>{' '}
          <a href="#" onClick={(e) => {e.preventDefault(); alert('Hacker News discussion coming soon')}}>Hacker News</a>
          {', '}
          <a href="#" onClick={(e) => {e.preventDefault(); alert('Twitter discussion coming soon')}}>Twitter</a>
        </div>
      </div>
    )
  }

  function getTimeAgo(date: Date): string {
    const now = new Date()
    const diffMs = now.getTime() - date.getTime()
    const diffHours = Math.floor(diffMs / (1000 * 60 * 60))
    const diffDays = Math.floor(diffHours / 24)
    const diffMinutes = Math.floor(diffMs / (1000 * 60))
    
    if (diffDays > 0) return `${diffDays} day${diffDays > 1 ? 's' : ''} ago`
    if (diffHours > 0) return `${diffHours} hour${diffHours > 1 ? 's' : ''} ago`
    if (diffMinutes > 0) return `${diffMinutes} minute${diffMinutes > 1 ? 's' : ''} ago`
    return 'Just now'
  }



  return (
    <div className="techmeme-container">
      {/* Header */}
      <header className="header">
        <div className="header-left">
          <a href="/" className="logo">AI News Hub</a>
        </div>
        <div className="header-right">
          <input
            type="text"
            placeholder="Search"
            value={searchText}
            onChange={(e) => setSearchText(e.target.value)}
            className="search-box"
          />
          <a href="#about">About</a>
          <a href="#sponsor">Sponsor</a>
          <a href="#jobs">Jobs</a>
        </div>
      </header>

      {/* Main Layout */}
      <div className="main-layout">
        {/* Central Column */}
        <main className="central-column">
          {isLoading && <div className="loading">Loading...</div>}
          {loadError && <div className="error">Error: {loadError}</div>}
          
          {!isLoading && !loadError && filteredArticles.length === 0 && (
            <div className="no-results">No stories found.</div>
          )}

          {!isLoading && !loadError && filteredArticles.map(article => (
            <StoryBlock key={article.id} article={article} />
          ))}
        </main>

        {/* Right Rail */}
        <aside className="right-rail">
          <div className="rail-section">
            <h3>Sponsor Posts</h3>
            <p>Sponsored content will appear here.</p>
          </div>
          
          <div className="rail-section">
            <h3>Who's Hiring</h3>
            <p>Job listings will appear here.</p>
          </div>
          
          <div className="rail-section">
            <h3>Upcoming Events</h3>
            <p>Event calendar will appear here.</p>
          </div>
        </aside>
      </div>

      {/* Footer */}
      <footer className="footer">
        <a href="#contact">Contact</a>
        <a href="#twitter">Twitter</a>
        <a href="#rss">RSS Feeds</a>
        <a href="#privacy">Privacy</a>
      </footer>
    </div>
  )
}

export default App
