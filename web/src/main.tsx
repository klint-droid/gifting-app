import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import App from './App'
import './styles.css'

const sharedHash = window.location.hash.match(/^#\/m\/([^/?#]+)/)
const sharedPath = window.location.pathname.match(/^\/m\/([^/]+)\/?$/)
const sharedSlug = sharedHash?.[1] ?? sharedPath?.[1]
if (sharedSlug) {
  window.location.replace(
    `/mountain/#/m/${encodeURIComponent(sharedSlug)}`,
  )
} else {
  createRoot(document.getElementById('root')!).render(
    <StrictMode>
      <App />
    </StrictMode>,
  )
}
