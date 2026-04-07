import Link from 'next/link'
import { USE_CASES, CATEGORY_COLORS, CATEGORY_ICONS, DIFFICULTY_COLORS } from '@/lib/use-cases'

export const metadata = {
  title: 'Use Cases | Azure PBMM Compliance',
  description: 'PBMM-compliant Azure infrastructure templates for government web portals, VM workloads, secure data storage, and containerized APIs.',
}

export default function UseCasesPage() {
  return (
    <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 py-14">
      {/* Header */}
      <div className="mb-10">
        <Link href="/" className="text-sm text-blue-700 hover:underline mb-3 inline-block">
          ← Dashboard
        </Link>
        <h1 className="text-3xl font-bold text-slate-900">PBMM Use-Case Templates</h1>
        <p className="text-slate-500 mt-2 max-w-2xl">
          Each template deploys a fully PBMM-compliant workload pattern using Azure Bicep.
          Pick the pattern closest to your workload and deploy in minutes.
        </p>
      </div>

      {/* Grid */}
      <div className="grid md:grid-cols-2 gap-6">
        {USE_CASES.map((uc) => (
          <div
            key={uc.id}
            className="bg-white border border-slate-200 rounded-2xl overflow-hidden shadow-sm hover:shadow-md transition-shadow flex flex-col"
          >
            {/* Card header */}
            <div className="p-6 flex-1">
              <div className="flex items-start justify-between mb-4">
                <span className="text-4xl">{CATEGORY_ICONS[uc.category]}</span>
                <div className="flex flex-col items-end gap-1.5">
                  <span className={`text-xs font-semibold px-2.5 py-1 rounded-full ${CATEGORY_COLORS[uc.category]}`}>
                    {uc.categoryLabel}
                  </span>
                  <span className={`text-xs font-medium px-2.5 py-1 rounded-full ${DIFFICULTY_COLORS[uc.difficulty]}`}>
                    {uc.difficulty}
                  </span>
                </div>
              </div>

              <h2 className="text-lg font-bold text-slate-900 mb-2">{uc.title}</h2>
              <p className="text-slate-500 text-sm leading-relaxed mb-5 line-clamp-3">
                {uc.shortDescription}
              </p>

              {/* Azure services pills */}
              <div className="flex flex-wrap gap-1.5 mb-5">
                {uc.services.slice(0, 4).map((svc) => (
                  <span
                    key={svc.name}
                    className="text-xs bg-slate-100 text-slate-600 px-2 py-0.5 rounded-md"
                  >
                    {svc.name}
                  </span>
                ))}
                {uc.services.length > 4 && (
                  <span className="text-xs bg-slate-100 text-slate-500 px-2 py-0.5 rounded-md">
                    +{uc.services.length - 4} more
                  </span>
                )}
              </div>

              {/* PBMM control highlights */}
              <div className="flex flex-wrap gap-1.5">
                {uc.pbmmControls.slice(0, 4).map((ctrl) => (
                  <span
                    key={ctrl.id}
                    className="text-xs font-mono bg-blue-50 text-blue-700 px-2 py-0.5 rounded-md border border-blue-100"
                  >
                    {ctrl.id}
                  </span>
                ))}
                {uc.pbmmControls.length > 4 && (
                  <span className="text-xs font-mono bg-blue-50 text-blue-500 px-2 py-0.5 rounded-md border border-blue-100">
                    +{uc.pbmmControls.length - 4}
                  </span>
                )}
              </div>
            </div>

            {/* Card footer */}
            <div className="px-6 py-4 bg-slate-50 border-t border-slate-100 flex items-center justify-between">
              <span className="text-xs text-slate-400">⏱ Deploy time: {uc.deployTime}</span>
              <Link
                href={`/use-cases/${uc.id}/`}
                className="text-sm font-semibold text-blue-700 hover:text-blue-900 transition-colors"
              >
                View details →
              </Link>
            </div>
          </div>
        ))}
      </div>

      {/* Bottom CTA */}
      <div className="mt-14 bg-blue-50 border border-blue-100 rounded-2xl p-8 flex flex-col md:flex-row items-center justify-between gap-6">
        <div>
          <h3 className="font-bold text-slate-900 text-lg mb-1">Need a custom workload pattern?</h3>
          <p className="text-slate-500 text-sm">
            Open an issue on GitHub or contribute a new Bicep template following the existing structure.
          </p>
        </div>
        <a
          href="https://github.com/KrishnaDistributedcomputing/azure-pbmm-compliance/issues/new"
          target="_blank"
          rel="noopener noreferrer"
          className="shrink-0 bg-blue-700 hover:bg-blue-800 text-white px-6 py-2.5 rounded-lg font-semibold text-sm transition-colors"
        >
          Request a Use Case
        </a>
      </div>
    </div>
  )
}
