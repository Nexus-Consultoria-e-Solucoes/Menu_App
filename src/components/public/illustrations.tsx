export function Neighborhood() {
  return (
    <svg className="neighborhood" aria-hidden="true" viewBox="0 0 430 216"
      fill="none" stroke="currentColor" strokeWidth="2.4" strokeLinejoin="round" strokeLinecap="round">
      <circle cx="325" cy="72" r="53" fill="var(--accent)" stroke="none" />
      <path d="M62 42q7-1 13 7 3-11 13-12m-4 28q6 0 10 5 4-8 10-8m128-36q8-2 14 6 4-8 11-10"/>
      <path d="M7 205h416M20 197v-85h87v85m-96-85h106v-9H11zm21-9V91h63v12m197 94V94h103v103m-112-103h120v-9H283z" fill="var(--secondary)" />
      {[37,66,308,337,366].map(x => (
        <path key={x} d={`M${x} 154v-19a8 8 0 0 1 16 0v19zm8-26v25m-8-12h16`} />
      ))}
      <path fill="var(--secondary)" d="M104 205V64h197v141zM98 64h209v-9H98z" />
      <path d="M119 79h48m71 0h48M159 205v-49a19 19 0 0 0-38 0v49m8-9v-40a11 11 0 0 1 22 0v40zm11-51v51m-11-29h22m26-28h106v47H177zm35 0v47m36-47v47m-77 7h118m-99-34 8-8m-8 19 13-13m59 2 8-8m-8 19 13-13"/>
      <path d="M185 72v7q0 6 5 6t5-6v-7m-5 0v18m30-18q-9 4-7 12h7m0-12v18m-12-11a6 6 0 1 1-12 0 6 6 0 1 1 12 0" />
      {Array.from({length: 12}, (_, i) => (
        <path key={i} fill={i % 2 ? "currentColor" : "var(--accent)"}
          d={`M${104 + i * 16.5} 96h16.5l${(i - 5) * 2} 22v2a9.25 9.25 0 0 1-18.5 0v-2z`} />
      ))}
      {[58,357].map(x => (
        <g key={x} transform={`translate(${x} 205)`}>
          <path fill="var(--secondary)" d="M-12-34c-28-10-8-69 9-71 20-3 42 60 13 71q-10 4-22 0z"/>
          <path d="M0-79v59m0-33-11-13m11 3 8-11m-23 54h30l-5 20h-20zm-12 20h54" />
        </g>
      ))}
      <path d="M179 205v-7h102v7m-150-161q-6-6 0-13t0-13m11 26q-6-6 0-13t0-13" />
    </svg>
  );
}

const symbols = {
  dish: "M2 18h20M4 15a8 8 0 0 1 16 0H4ZM12 7V4m-2 0h4",
  search: "M17 10a7 7 0 1 1-14 0 7 7 0 1 1 14 0Zm-2 5 6 6",
  arrow: "M4 12h16m-7-7 7 7-7 7",
  pin: "M20 10c0 6-8 12-8 12S4 16 4 10a8 8 0 1 1 16 0Zm-5 0a3 3 0 1 1-6 0 3 3 0 1 1 6 0Z",
  down: "M6 9l6 6 6-6",
};

export function Icon({ name }: { name: keyof typeof symbols }) {
  return (
    <svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" fill="none"
      stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round">
      <path d={symbols[name]} />
    </svg>
  );
}
