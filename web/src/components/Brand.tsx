export function Brand({ onClick }: { onClick?: () => void }) {
  return (
    <button type="button" className="brand" onClick={onClick} aria-label="Gift Mountain home">
      <img src="/app-icon.png" alt="" />
      <span>Gift Mountain</span>
    </button>
  )
}
