'use client';

import { useEffect, useState } from 'react';

type Kind = 'gonderi' | 'profil' | 'oda';

const LABELS: Record<Kind, string> = {
  gonderi: 'gönderi',
  profil: 'profil',
  oda: 'oda',
};

export default function DeepLinkBar() {
  const [state, setState] = useState<{ kind: Kind; target: string } | null>(null);

  useEffect(() => {
    const params = new URLSearchParams(window.location.search);
    let kind: Kind | null = null;
    let target = 'websachat://app';

    if (params.get('p')) {
      kind = 'gonderi';
      target = 'websachat://app/?p=' + encodeURIComponent(params.get('p')!);
    } else if (params.get('u')) {
      kind = 'profil';
      target = 'websachat://app/?u=' + encodeURIComponent(params.get('u')!);
    } else if (params.get('r')) {
      kind = 'oda';
      target = 'websachat://app/?r=' + encodeURIComponent(params.get('r')!);
    }

    if (!kind) return;
    setState({ kind, target });

    // Try the app once on load; the bar stays as a manual fallback.
    const timer = setTimeout(() => {
      window.location.href = target;
    }, 350);
    return () => clearTimeout(timer);
  }, []);

  if (!state) return null;

  return (
    <div className="deeplink-bar show" role="status" aria-live="polite">
      <div>
        <b>Bu {LABELS[state.kind]} Websachat’te</b>
        <span>Uygulama yüklüyse doğrudan açılır.</span>
      </div>
      <a href={state.target}>Aç</a>
    </div>
  );
}
