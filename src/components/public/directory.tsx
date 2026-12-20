import Link from "next/link";
import Image from "next/image";
import type { Directory, DirectoryFilters } from "@/lib/directory";
import { publicCopy } from "@/lib/localization/pt-BR";
import { Icon } from "./illustrations";

type Props = { filters: DirectoryFilters; directory: Directory | null };

export function DirectorySearch({ filters, directory }: Props) {
  const city = directory?.selectedCity ?? filters.cidade;
  const cities = directory?.cities ?? [];
  const cuisines = directory?.cuisines ?? [];
  return (
    <form className="directory-search" role="search" action="/" method="get">
      <label>
        <span>{publicCopy.directory.restaurant}</span>
        <span><Icon name="search" />
          <input type="search" name="nome" placeholder={publicCopy.directory.searchName} defaultValue={filters.nome} />
        </span>
      </label>
      <label>
        <span>{publicCopy.directory.city}</span>
        <span>
          <select name="cidade" defaultValue={city}>
            <option value="">{publicCopy.directory.allCities}</option>
            {city && !cities.includes(city) && <option>{city}</option>}
            {cities.map(value => <option key={value}>{value}</option>)}
          </select>
          <Icon name="down" />
        </span>
      </label>
      <label>
        <span>{publicCopy.directory.cuisine}</span>
        <span>
          <select name="cozinha" defaultValue={filters.cozinha}>
            <option value="">{publicCopy.directory.allCuisines}</option>
            {filters.cozinha && !cuisines.some(([slug]) => slug === filters.cozinha) &&
              <option value={filters.cozinha}>{filters.cozinha}</option>}
            {cuisines.map(([slug, name]) => <option key={slug} value={slug}>{name}</option>)}
          </select>
          <Icon name="down" />
        </span>
      </label>
      <button type="submit">{publicCopy.search} <Icon name="arrow" /></button>
    </form>
  );
}

export function DirectoryResults({ filters, directory }: Props) {
  const filtered = Object.values(filters).some(Boolean);
  const units = directory?.units ?? [];
  return (
    <section className="directory-results" aria-labelledby="directory-title">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <h2 id="directory-title">{filtered ? publicCopy.directory.results : publicCopy.directory.restaurants}</h2>
        {filtered && <Link href="/">{publicCopy.clearFilters}</Link>}
      </div>
      {units.length ? (
        <ul>
          {units.map(unit => (
            <li key={unit.href}>
              <Link className="directory-unit" href={unit.href} prefetch={false}>
                <span aria-hidden="true" className="overflow-hidden">
                  {unit.image ? <Image src={unit.image} alt="" width={72} height={72}
                    className="size-full object-cover" unoptimized /> : Array.from(unit.brand.trim())[0]}
                </span>
                <div>
                  {unit.cuisines.length > 0 && <p>{unit.cuisines.join(" · ")}</p>}
                  <h3>{unit.brand}{unit.brand !== unit.name && ` — ${unit.name}`}</h3>
                  {unit.address && <p className="flex gap-2"><Icon name="pin" />{unit.address}</p>}
                </div>
                <Icon name="arrow" />
              </Link>
            </li>
          ))}
        </ul>
      ) : (
        <div className="directory-empty">
          <Icon name={filtered ? "search" : "dish"} />
          {!directory ? (
            <><h3>{publicCopy.directory.loadError}</h3><p>{publicCopy.directory.tryAgain}</p></>
          ) : filtered ? (
            <><h3>{publicCopy.directory.noResults}</h3><p>{publicCopy.directory.changeFilters}</p></>
          ) : (
            <><h3>{publicCopy.directory.empty}</h3><p>{publicCopy.directory.emptyDescription}</p></>
          )}
        </div>
      )}
    </section>
  );
}
