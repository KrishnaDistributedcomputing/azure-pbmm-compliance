import Link from 'next/link'
import { notFound } from 'next/navigation'
import { USE_CASES, getUseCase, CATEGORY_COLORS, CATEGORY_ICONS, DIFFICULTY_COLORS } from '@/lib/use-cases'

const GITHUB_BASE = 'https://github.com/KrishnaDistributedcomputing/azure-pbmm-compliance'

export function generateStaticParams() {
  return USE_CASES.map((uc) => ({ id: uc.id }))
}

export async function generateMetadata({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params
  const uc = getUseCase(id)
  if (!uc) return {}
  return {
    title: `${uc.title} | Azure PBMM Compliance`,
    description: uc.shortDescription,
  }
}

const CONTROL_FAMILY_COLORS: Record<string, string> = {
  'System and Communications Protection': 'bg-purple-100 text-purple-700',
  'Access Control': 'bg-blue-100 text-blue-700',
  'Audit and Accountability': 'bg-orange-100 text-orange-700',
  'Contingency Planning': 'bg-yellow-100 text-yellow-700',
  'System and Information Integrity': 'bg-red-100 text-red-700',
  'Identification and Authentication': 'bg-teal-100 text-teal-700',
  'System and Services Acquisition': 'bg-green-100 text-green-700',
}

export default async function UseCaseDetailPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params
  const uc = getUseCase(id)
  if (!uc) notFound()

  return (
    <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 py-10">
      {/* Breadcrumb */}
      <nav className="flex items-center gap-2 text-sm text-slate-500 mb-6">
        <Link href="/" className="hover:text-blue-700 transition-colors">Dashboard</Link>
        <span>/</span>
        <Link href="/use-cases/" className="hover:text-blue-700 transition-colors">Use Cases</Link>
        <span>/</span>
        <span className="text-slate-800 font-medium">{uc.title}</span>
      </nav>

      {/* Hero */}
      <div className="bg-white border border-slate-200 rounded-2xl p-8 mb-8 shadow-sm">
        <div className="flex flex-wrap items-start justify-between gap-4 mb-5">
          <div className="flex items-center gap-4">
            <span className="text-5xl">{CATEGORY_ICONS[uc.category]}</span>
            <div>
              <div className="flex flex-wrap gap-2 mb-2">
                <span className={`text-xs font-semibold px-2.5 py-1 rounded-full ${CATEGORY_COLORS[uc.category]}`}>
                  {uc.categoryLabel}
                </span>
                <span className={`text-xs font-medium px-2.5 py-1 rounded-full ${DIFFICULTY_COLORS[uc.difficulty]}`}>
                  {uc.difficulty}
                </span>
              </div>
              <h1 className="text-2xl font-bold text-slate-900">{uc.title}</h1>
            </div>
          </div>
          <div className="flex items-center gap-3 text-sm text-slate-500">
            <span>⏱ {uc.deployTime}</span>
            <span>·</span>
            <span>{uc.services.length} services</span>
            <span>·</span>
            <span>{uc.pbmmControls.length} controls</span>
          </div>
        </div>
        <p className="text-slate-600 leading-relaxed">{uc.fullDescription}</p>
      </div>

      <div className="grid lg:grid-cols-3 gap-8">
        {/* Left column: services + controls */}
        <div className="lg:col-span-2 space-y-8">

          {/* Azure Services */}
          <section className="bg-white border border-slate-200 rounded-2xl p-6 shadow-sm">
            <h2 className="text-lg font-bold text-slate-900 mb-5 flex items-center gap-2">
              <span>☁️</span> Azure Services
            </h2>
            <div className="space-y-4">
              {uc.services.map((svc) => (
                <div key={svc.name} className="flex gap-4 items-start p-3 rounded-xl hover:bg-slate-50 transition-colors">
                  <div className="flex-1 min-w-0">
                    <div className="font-semibold text-slate-800 text-sm">{svc.name}</div>
                    <div className="text-xs text-slate-500 mt-0.5 mb-1.5">{svc.role}</div>
                    <div className="text-xs text-blue-700 bg-blue-50 rounded-md px-2 py-1 inline-block">
                      ✓ {svc.complianceNote}
                    </div>
                  </div>
                </div>
              ))}
            </div>
          </section>

          {/* PBMM Controls */}
          <section className="bg-white border border-slate-200 rounded-2xl p-6 shadow-sm">
            <h2 className="text-lg font-bold text-slate-900 mb-5 flex items-center gap-2">
              <span>🛡️</span> PBMM / ITSG-33 Controls Addressed
            </h2>
            <div className="overflow-x-auto">
              <table className="w-full text-sm">
                <thead>
                  <tr className="border-b border-slate-100">
                    <th className="text-left text-xs font-semibold text-slate-500 uppercase tracking-wide pb-2 pr-4 w-16">
                      ID
                    </th>
                    <th className="text-left text-xs font-semibold text-slate-500 uppercase tracking-wide pb-2 pr-4">
                      Control Name
                    </th>
                    <th className="text-left text-xs font-semibold text-slate-500 uppercase tracking-wide pb-2">
                      Family
                    </th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-50">
                  {uc.pbmmControls.map((ctrl) => (
                    <tr key={ctrl.id} className="hover:bg-slate-50 transition-colors">
                      <td className="py-2.5 pr-4">
                        <span className="font-mono font-bold text-blue-700 text-xs bg-blue-50 px-1.5 py-0.5 rounded">
                          {ctrl.id}
                        </span>
                      </td>
                      <td className="py-2.5 pr-4 text-slate-700 font-medium text-sm">{ctrl.name}</td>
                      <td className="py-2.5">
                        <span
                          className={`text-xs px-2 py-0.5 rounded-full ${
                            CONTROL_FAMILY_COLORS[ctrl.family] ?? 'bg-slate-100 text-slate-600'
                          }`}
                        >
                          {ctrl.family}
                        </span>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </section>

          {/* Compliance features checklist */}
          <section className="bg-white border border-slate-200 rounded-2xl p-6 shadow-sm">
            <h2 className="text-lg font-bold text-slate-900 mb-5 flex items-center gap-2">
              <span>✅</span> Compliance Features
            </h2>
            <ul className="space-y-2">
              {uc.complianceFeatures.map((feat) => (
                <li key={feat} className="flex items-start gap-2.5 text-sm text-slate-600">
                  <span className="text-green-500 mt-0.5 shrink-0">✓</span>
                  <span>{feat}</span>
                </li>
              ))}
            </ul>
          </section>
        </div>

        {/* Right column: deployment steps + links */}
        <div className="space-y-6">
          {/* Deploy steps */}
          <section className="bg-white border border-slate-200 rounded-2xl p-6 shadow-sm">
            <h2 className="text-base font-bold text-slate-900 mb-5 flex items-center gap-2">
              <span>🚀</span> Deployment Steps
            </h2>
            <ol className="space-y-5">
              {uc.deploymentSteps.map((step) => (
                <li key={step.step} className="flex gap-3">
                  <div className="shrink-0 w-6 h-6 rounded-full bg-blue-700 text-white text-xs font-bold flex items-center justify-center mt-0.5">
                    {step.step}
                  </div>
                  <div className="flex-1 min-w-0">
                    <div className="font-semibold text-slate-800 text-sm mb-1.5">{step.title}</div>
                    <div className="bg-slate-900 rounded-lg p-3 overflow-x-auto">
                      <pre className="text-xs text-green-400 font-mono whitespace-pre-wrap break-words leading-relaxed">
                        {step.azureCli}
                      </pre>
                    </div>
                    {step.powershell && (
                      <details className="mt-2">
                        <summary className="text-xs text-slate-500 cursor-pointer hover:text-slate-700 select-none">
                          PowerShell alternative
                        </summary>
                        <div className="bg-slate-900 rounded-lg p-3 mt-1 overflow-x-auto">
                          <pre className="text-xs text-blue-300 font-mono whitespace-pre-wrap break-words leading-relaxed">
                            {step.powershell}
                          </pre>
                        </div>
                      </details>
                    )}
                  </div>
                </li>
              ))}
            </ol>
          </section>

          {/* Template links */}
          <section className="bg-white border border-slate-200 rounded-2xl p-6 shadow-sm">
            <h2 className="text-base font-bold text-slate-900 mb-4 flex items-center gap-2">
              <span>📁</span> Template Files
            </h2>
            <a
              href={`${GITHUB_BASE}/${uc.githubPath}`}
              target="_blank"
              rel="noopener noreferrer"
              className="flex items-center gap-2 text-sm text-blue-700 hover:text-blue-900 font-medium hover:underline"
            >
              <svg viewBox="0 0 24 24" className="w-4 h-4 fill-current shrink-0" aria-hidden>
                <path d="M12 0C5.37 0 0 5.37 0 12c0 5.31 3.435 9.795 8.205 11.385.6.105.825-.255.825-.57 0-.285-.015-1.23-.015-2.235-3.015.555-3.795-.735-4.035-1.41-.135-.345-.72-1.41-1.23-1.695-.42-.225-1.02-.78-.015-.795.945-.015 1.62.87 1.845 1.23 1.08 1.815 2.805 1.305 3.495.99.105-.78.42-1.305.765-1.605-2.67-.3-5.46-1.335-5.46-5.925 0-1.305.465-2.385 1.23-3.225-.12-.3-.54-1.53.12-3.18 0 0 1.005-.315 3.3 1.23.96-.27 1.98-.405 3-.405s2.04.135 3 .405c2.295-1.56 3.3-1.23 3.3-1.23.66 1.65.24 2.88.12 3.18.765.84 1.23 1.905 1.23 3.225 0 4.605-2.805 5.625-5.475 5.925.435.375.81 1.095.81 2.22 0 1.605-.015 2.895-.015 3.3 0 .315.225.69.825.57A12.02 12.02 0 0 0 24 12c0-6.63-5.37-12-12-12z" />
              </svg>
              {uc.bicepTemplate}
            </a>
            <div className="mt-4 p-3 bg-amber-50 border border-amber-100 rounded-lg text-xs text-amber-800 leading-relaxed">
              <strong>Note:</strong> Review all parameters and security settings with your security and compliance team before deploying to a production environment.
            </div>
          </section>

          {/* Navigation */}
          <div className="flex flex-col gap-2">
            {(() => {
              const idx = USE_CASES.findIndex((u) => u.id === uc.id)
              const prev = USE_CASES[idx - 1]
              const next = USE_CASES[idx + 1]
              return (
                <>
                  {prev && (
                    <Link
                      href={`/use-cases/${prev.id}/`}
                      className="flex items-center gap-2 p-3 bg-white border border-slate-200 rounded-xl text-sm hover:border-blue-300 transition-colors"
                    >
                      <span className="text-slate-400">←</span>
                      <div>
                        <div className="text-xs text-slate-400">Previous</div>
                        <div className="font-medium text-slate-700">{prev.title}</div>
                      </div>
                    </Link>
                  )}
                  {next && (
                    <Link
                      href={`/use-cases/${next.id}/`}
                      className="flex items-center gap-2 p-3 bg-white border border-slate-200 rounded-xl text-sm hover:border-blue-300 transition-colors"
                    >
                      <div className="flex-1">
                        <div className="text-xs text-slate-400">Next</div>
                        <div className="font-medium text-slate-700">{next.title}</div>
                      </div>
                      <span className="text-slate-400">→</span>
                    </Link>
                  )}
                </>
              )
            })()}
          </div>
        </div>
      </div>
    </div>
  )
}
