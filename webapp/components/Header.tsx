import Link from 'next/link'

const GITHUB_URL = 'https://github.com/KrishnaDistributedcomputing/azure-pbmm-compliance'

export default function Header() {
  return (
    <header style={{ backgroundColor: '#1c3f6e' }} className="text-white shadow-lg">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="flex items-center justify-between h-16">
          {/* Brand */}
          <Link href="/" className="flex items-center gap-3 hover:opacity-90 transition-opacity">
            <span className="text-3xl leading-none select-none" aria-hidden="true">🍁</span>
            <div>
              <div className="font-bold text-lg leading-tight">Azure PBMM Compliance</div>
              <div className="text-xs text-blue-200 leading-tight">
                Canada Federal Protected B · Medium Integrity · Medium Availability
              </div>
            </div>
          </Link>

          {/* Nav */}
          <nav className="hidden md:flex items-center gap-1 text-sm">
            <Link
              href="/"
              className="px-3 py-2 rounded-md hover:bg-white/10 transition-colors"
            >
              Dashboard
            </Link>
            <Link
              href="/use-cases/"
              className="px-3 py-2 rounded-md hover:bg-white/10 transition-colors"
            >
              Use Cases
            </Link>
            <a
              href={`${GITHUB_URL}/blob/main/QUICKSTART.md`}
              target="_blank"
              rel="noopener noreferrer"
              className="px-3 py-2 rounded-md hover:bg-white/10 transition-colors"
            >
              Quick Start
            </a>
            <a
              href={GITHUB_URL}
              target="_blank"
              rel="noopener noreferrer"
              className="ml-2 flex items-center gap-1.5 bg-white/10 hover:bg-white/20 px-3 py-1.5 rounded-md transition-colors font-medium"
            >
              <svg viewBox="0 0 24 24" className="w-4 h-4 fill-current shrink-0" aria-hidden="true">
                <path d="M12 0C5.37 0 0 5.37 0 12c0 5.31 3.435 9.795 8.205 11.385.6.105.825-.255.825-.57 0-.285-.015-1.23-.015-2.235-3.015.555-3.795-.735-4.035-1.41-.135-.345-.72-1.41-1.23-1.695-.42-.225-1.02-.78-.015-.795.945-.015 1.62.87 1.845 1.23 1.08 1.815 2.805 1.305 3.495.99.105-.78.42-1.305.765-1.605-2.67-.3-5.46-1.335-5.46-5.925 0-1.305.465-2.385 1.23-3.225-.12-.3-.54-1.53.12-3.18 0 0 1.005-.315 3.3 1.23.96-.27 1.98-.405 3-.405s2.04.135 3 .405c2.295-1.56 3.3-1.23 3.3-1.23.66 1.65.24 2.88.12 3.18.765.84 1.23 1.905 1.23 3.225 0 4.605-2.805 5.625-5.475 5.925.435.375.81 1.095.81 2.22 0 1.605-.015 2.895-.015 3.3 0 .315.225.69.825.57A12.02 12.02 0 0 0 24 12c0-6.63-5.37-12-12-12z" />
              </svg>
              GitHub
            </a>
          </nav>
        </div>
      </div>
    </header>
  )
}
