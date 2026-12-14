import * as api from "./api.js";
import { heading, loading, empty, failure, link, icon, escapeHTML, recipeCard, matchCard,
  pagination, navigate, format, quantity, action, toast } from "./ui.js";

const PAGE_SIZE = 12;
const filterFields = [
  ["name", "Recipe name", "text", "What are you craving?"],
  ["country", "Country", "text", "Country name or code"],
  ["category", "Category", "text", "e.g. main, soup"],
  ["max_minutes", "Maximum time · min", "number", "Any time"],
  ["max_calories", "Maximum calories · kcal", "number", "Any calories"],
  ["min_protein", "Minimum protein · g", "number", "Any protein"],
  ["max_fat", "Maximum fat · g", "number", "Any fat"],
  ["max_carbs", "Maximum carbs · g", "number", "Any carbs"],
];
function pageOffset(params) {
  const offset = Number(params.get("offset") || 0);
  return Number.isSafeInteger(offset) && offset >= 0 && offset <= 2147483647 ? offset : 0;
}

export async function renderRecipes(root, { signal, params }) {
  root.innerHTML = heading("THE RECIPE COLLECTION", "Find your next favorite.", "A little less searching. A little more cooking.")
    + `<form id="recipe-search" class="filter-panel">
      <div class="filter-grid">${filterFields.map(([name, label, type, placeholder]) =>
        `<label>${label}<input name="${name}" type="${type}" ${type === "number" ? 'min="0" max="99999999.99" step="any"' : `maxlength="${name === "name" ? 200 : 100}"`}
        placeholder="${placeholder}" value="${escapeHTML(params.get(name) || "")}"></label>`).join("")}</div>
      <div class="filter-actions"><span>Per serving. Calculated from USDA when the calculation covers at least 80% of the ingredients and is within 2× of the recipe's own calories; otherwise the recipe's figures.</span><button class="button quiet" type="button" id="clear-filters">Clear filters</button><button class="button" type="submit">${icon("search")} Search recipes</button></div>
    </form><div id="search-results" aria-live="polite"></div><div id="search-pagination"></div>`;
  root.querySelector("#recipe-search").addEventListener("submit", event => {
    event.preventDefault();
    const values = new URLSearchParams();
    for (const [key, value] of new FormData(event.currentTarget)) {
      if (String(value).trim()) values.set(key, String(value).trim());
    }
    navigate(`/recipes${values.size ? `?${values}` : ""}`);
  });
  root.querySelector("#clear-filters").onclick = () => navigate("/recipes");
  const load = async () => {
    const target = root.querySelector("#search-results");
    loading(target, "Searching the recipe collection…");
    try {
      const offset = pageOffset(params);
      const filters = Object.fromEntries(filterFields.map(([key]) => [key, params.get(key)]));
      const data = await api.list("/recipes", "recipes", { ...filters, limit: PAGE_SIZE + 1, offset }, signal);
      if (signal.aborted) return;
      const rows = data.rows.slice(0, PAGE_SIZE);
      target.innerHTML = rows.length
        ? `<div class="results-heading"><h2>Your recipe discoveries</h2><span>Showing ${offset + 1}–${offset + rows.length}</span></div><div class="recipe-grid">${rows.map(row => recipeCard(row)).join("")}</div>`
        : empty("No recipes found", "Try a broader name, a little more time, or fewer filters.", link("#/recipes", "Explore all recipes", "secondary"));
      pagination(root.querySelector("#search-pagination"), { offset, limit: PAGE_SIZE, hasNext: data.rows.length > PAGE_SIZE }, next => {
        const nextParams = new URLSearchParams(params);
        nextParams.set("offset", next);
        navigate(`/recipes?${nextParams}`);
      });
    } catch (error) { if (!signal.aborted) failure(target, error, load); }
  };
  await load();
}

export async function renderRecommendations(root, { signal, params }) {
  root.innerHTML = heading("A LITTLE LESS WASTE, A LOT MORE POSSIBILITY", "What can I cook?", "Good things are already in your kitchen. Here's where to start.", link("#/pantry", "View my pantry", "secondary"))
    + `<div class="info-strip">${icon("leaf")} <p><strong>Made for your pantry.</strong> Recipes are ranked by the ingredients you already have. Ingredients match through their USDA food (red onion counts as onion). Salt, pepper and other "to taste" items are not counted. When both amounts are known, quantities are compared too.</p></div>
       <div id="match-results" aria-live="polite"></div><div id="match-pagination"></div>`;
  const load = async () => {
    const target = root.querySelector("#match-results");
    loading(target, "Matching recipes to your pantry…");
    try {
      const offset = pageOffset(params);
      const data = await api.list("/recommendations/pantry", "recipes", { limit: PAGE_SIZE + 1, offset }, signal);
      if (signal.aborted) return;
      target.innerHTML = data.rows.length
        ? `<div class="results-heading"><h2>${offset ? "More possibilities" : "Your best matches"}</h2><span>Best match first</span></div><div class="match-grid">${data.rows.slice(0, PAGE_SIZE).map(row => matchCard(row)).join("")}</div>`
        : empty("No recipes to match yet", "Recipes with ingredients will appear here when available.", link("#/recipes", "Browse recipes"));
      pagination(root.querySelector("#match-pagination"), { offset, limit: PAGE_SIZE, hasNext: data.rows.length > PAGE_SIZE },
        next => navigate(`/recommendations?offset=${next}`));
    } catch (error) { if (!signal.aborted) failure(target, error, load); }
  };
  await load();
}

export async function renderDetails(root, { signal, recipeId }) {
  loading(root, "Opening your recipe…");
  try {
    const data = await api.recipe(recipeId, signal);
    if (signal.aborted) return;
    document.title = `${data.recipe_name} · FoodWise`;
    root.innerHTML = `<a class="back-link" href="#/recommendations">← Back to pantry matches</a>
      <header class="detail-heading"><div><div class="tag-row"><span class="badge">${escapeHTML(data.category || "Uncategorized")}</span><span>${escapeHTML(data.country || "Country not listed")}</span>${data.difficulty ? `<span>· ${escapeHTML(data.difficulty)}</span>` : ""}</div>
      <h1>${escapeHTML(data.recipe_name)}</h1>${data.native_name && data.native_name !== data.recipe_name ? `<p class="native-name">${escapeHTML(data.native_name)}</p>` : ""}
      <p class="lede">${escapeHTML(data.summary || "")}</p></div><div id="favorite-control" class="favorite-control" aria-live="polite"></div></header>
      <div class="detail-stats">
        ${[["Prep time", data.prep_minutes, " min"], ["Cook time", data.cook_minutes, " min"], ["Calories", data.kcal, " kcal"], ["Protein", data.protein_g, " g"], ["Fat", data.fat_g, " g"], ["Carbs", data.carbs_g, " g"]].map(([label, value, unit]) => `<div><span>${label}</span><strong>${format(value, unit)}</strong></div>`).join("")}
      </div><p class="nutrition-note">Nutrition per serving · ${sourceLabel(data.nutrition_source)}${data.base_servings ? ` · Recipe makes ${format(data.base_servings)} servings` : ""}</p>
      <section id="nutrition-section" class="surface nutrition-panel" aria-live="polite"></section>
      <div class="detail-grid"><aside><section class="surface ingredient-panel"><div class="section-heading"><h2>Ingredients</h2><span class="badge neutral">${data.ingredients.length} lines</span></div>
        ${data.ingredients.length ? `<ul class="ingredient-list">${data.ingredients.map(row => `<li><div><strong>${escapeHTML(row.ingredient_name)}</strong>${row.note ? `<small>${escapeHTML(row.note)}</small>` : ""}</div><span>${escapeHTML(quantity(row))}</span></li>`).join("")}</ul>` : `<p class="muted">No ingredients have been listed for this recipe.</p>`}
      </section><section id="missing-section" class="surface missing-panel" aria-live="polite"></section></aside>
      <section class="surface steps-panel"><p class="eyebrow">LET'S MAKE SOMETHING GOOD</p><h2>In the kitchen</h2>
        ${data.steps.length ? `<ol class="steps-list">${data.steps.map(step => `<li><span class="step-number">${step.step_no}</span><div><p>${escapeHTML(step.instruction)}</p>${step.minutes == null ? "" : `<small>${icon("clock")} ${format(step.minutes, " min")}</small>`}</div></li>`).join("")}</ol>` : `<p class="muted">Preparation steps aren't available for this recipe yet.</p>`}
      </section></div>`;
    const loadMissing = async () => {
      const target = root.querySelector("#missing-section");
      loading(target, "Checking your pantry…");
      try {
        const response = await api.request(`/recipes/${recipeId}/missing-ingredients`, { signal });
        const rows = api.expectRows(response, "missing_ingredients");
        if (signal.aborted) return;
        target.innerHTML = `<h2>What to buy</h2>${rows.length
          ? `<p class="muted">A shopping list for this recipe, compared with your pantry. Salt, pepper and "to taste" items are left out.</p><ul class="ingredient-list shopping-list">${rows.map(row => `<li><div><strong>${escapeHTML(row.missing_ingredient)}</strong><small>${escapeHTML(shoppingNote(row))}</small></div><span>${escapeHTML(toBuy(row))}</span></li>`).join("")}</ul>${link("#/pantry", "Update my pantry", "secondary")}`
          : `<div class="all-ready">${icon("check")}<p><strong>You already have everything you need.</strong><span>Based on the foods and amounts in your pantry.</span></p></div>`}`;
      } catch (error) { if (!signal.aborted) failure(target, error, loadMissing); }
    };
    const loadFavorite = async () => {
      const target = root.querySelector("#favorite-control");
      target.innerHTML = '<span class="muted" role="status">Checking favorites…</span>';
      try {
        const favorites = await api.all("/favorites", "favorites", signal);
        if (signal.aborted) return;
        let saved = favorites.some(row => row.recipe_id === data.recipe_id);
        const paint = () => {
          target.innerHTML = `<button class="button ${saved ? "secondary" : ""}" id="toggle-favorite" aria-pressed="${saved}">${icon("heart")} ${saved ? "Remove favorite" : "Add to favorites"}</button>`;
          target.querySelector("button").onclick = event => action(event.currentTarget, async () => {
            if (saved) await api.deleteFavorite(data.recipe_id);
            else await api.saveFavorite(data.recipe_id);
            saved = !saved;
            toast(saved ? "Saved to your favorites." : "Removed from your favorites.");
            if (!signal.aborted) paint();
          });
        };
        paint();
      } catch (error) { if (!signal.aborted) failure(target, error, loadFavorite); }
    };
    const loadNutrition = async () => {
      const target = root.querySelector("#nutrition-section");
      loading(target, "Calculating nutrition from USDA data…");
      try {
        const nutrition = await api.nutrition(recipeId, signal);
        if (signal.aborted) return;
        renderNutrition(target, nutrition, data);
      } catch (error) { if (!signal.aborted) failure(target, error, loadNutrition); }
    };
    await Promise.all([loadMissing(), loadFavorite(), loadNutrition()]);
  } catch (error) { if (!signal.aborted) failure(root, error, () => renderDetails(root, { signal, recipeId })); }
}

export const sourceLabel = source => source === "usda" ? "calculated from USDA" : "recipe's own figures";
const grams = value => value == null ? "" : `${format(value)} g`;
/** "Not in pantry" or "You have 100 g of 400 g". */
function shoppingNote(row) {
  if (row.status === "missing") return "Not in your pantry";
  return `Not enough: you have ${grams(row.have_grams)} of ${grams(row.needed_grams)}`;
}
const COUNT_UNITS = new Set(["piece", "clove", "slice", "sprig"]);
/** How much to buy, in the recipe's unit when possible ("4 piece", "360 ml"), else grams or the recipe amount. */
function toBuy(row) {
  if (row.to_buy_quantity != null && row.to_buy_quantity > 0 && row.unit) {
    const q = row.to_buy_quantity;
    const amount = COUNT_UNITS.has(row.unit) ? Math.ceil(q) : q >= 10 ? Math.round(q) : Math.round(q * 10) / 10;
    return `${format(amount)} ${row.unit}`;
  }
  if (row.to_buy_grams != null && row.to_buy_grams > 0) return grams(row.to_buy_grams);
  return quantity(row);
}

const NUTRIENTS = [
  { key: "kcal", label: "Calories", unit: " kcal", recipe: "calories_per_serving" },
  { key: "protein_g", label: "Protein", unit: " g", recipe: "protein_g_per_serving" },
  { key: "fat_g", label: "Fat", unit: " g", recipe: "fat_g_per_serving" },
  { key: "carbs_g", label: "Carbs", unit: " g", recipe: "carbs_g_per_serving" },
];
const NOT_COUNTED = {
  no_usda_food: () => "no USDA match",
  no_weight: row => `no weight known for “${row.unit || "unit"}”`,
  negligible: row => row.unit === "pinch" ? "a pinch" : "to taste",
};

/** Why the USDA calculation was not used (same rule as the recipe_nutrition view). */
function whyRecipe(nutrition, recipe) {
  if (nutrition.lines_total > 0 && nutrition.lines_counted < 0.8 * nutrition.lines_total) return "fewer than 80% of the ingredients could be counted";
  const usda = nutrition.per_serving.kcal, own = recipe.calories_per_serving;
  if (usda > 0 && own > 0 && (usda > 2 * own || usda < own / 2)) return "the calculation differs from the recipe by more than 2×";
  return "the calculation is not complete";
}

/** "25 g per serving (100 g in recipe)"; only the recipe amount when servings are unknown. */
function gramsLabel(grams, servings) {
  if (!(servings > 0)) return `${format(grams, " g")} in recipe`;
  return `${format(Math.round(10 * grams / servings) / 10, " g")} per serving (${format(grams, " g")} in recipe)`;
}

/** "Where the nutrition comes from": USDA totals per serving and a bar per ingredient. */
function renderNutrition(target, nutrition, recipe) {
  const counted = nutrition.ingredients.filter(row => row.status === "counted");
  const skipped = nutrition.ingredients.filter(row => row.status !== "counted");
  if (!counted.length) {
    target.innerHTML = `<p class="eyebrow">CALCULATED FROM USDA</p><h2>Where the nutrition comes from</h2>
      <p class="muted nutrition-lede">None of this recipe's ingredients are linked to USDA foods yet, so it can't be calculated.</p>`;
    return;
  }
  const paint = selected => {
    const nutrient = NUTRIENTS.find(item => item.key === selected);
    const values = counted.map(row => row[selected] ?? 0);
    const total = values.reduce((sum, value) => sum + value, 0);
    const max = Math.max(...values, 0);
    const rows = counted.map((row, index) => ({ row, value: values[index] }))
      .sort((a, b) => b.value - a.value);
    target.innerHTML = `<p class="eyebrow">CALCULATED FROM USDA</p>
      <div class="section-heading"><h2>Where the nutrition comes from</h2>
        <span class="badge neutral">${nutrition.lines_counted} of ${nutrition.lines_total} ingredients counted</span></div>
      <p class="muted nutrition-lede">All values are per serving${nutrition.base_servings > 0 ? ` (the recipe makes ${format(nutrition.base_servings)})` : ""}, from USDA FoodData Central values for each ingredient. The recipe's own figures are shown for comparison.</p>
      ${recipe.nutrition_source === "recipe" ? `<p class="source-note">Search and the figures above use the recipe's own values: ${escapeHTML(whyRecipe(nutrition, recipe))}.</p>` : ""}
      <div class="nutrient-tabs" role="group" aria-label="Choose a nutrient">${NUTRIENTS.map(item => `
        <button type="button" class="nutrient-tab" data-nutrient="${item.key}" aria-pressed="${item.key === selected}">
          <span>${item.label}</span><strong>${format(nutrition.per_serving[item.key], item.unit)}</strong>
          <small>Recipe: ${format(recipe[item.recipe], item.unit)}</small></button>`).join("")}</div>
      <ul class="breakdown" aria-label="${nutrient.label} by ingredient">${rows.map(({ row, value }) => `
        <li><div class="breakdown-name"><strong>${escapeHTML(row.ingredient_name)}</strong>
          <small>${gramsLabel(row.grams, nutrition.base_servings)} · ${escapeHTML(row.usda_food || "")}</small></div>
        <div class="bar-track" aria-hidden="true"><span style="width:${max > 0 ? 100 * value / max : 0}%"></span></div>
        <div class="breakdown-value"><strong>${format(Math.round(value * 10) / 10, nutrient.unit)}</strong>
          <small>${total > 0 ? format(Math.round(1000 * value / total) / 10, "%") : "–"}</small></div></li>`).join("")}</ul>
      ${skipped.length ? `<p class="breakdown-note">Not counted: ${skipped.map(row =>
        `${escapeHTML(row.ingredient_name)} (${escapeHTML(NOT_COUNTED[row.status](row))})`).join(" · ")}</p>` : ""}
      <p class="breakdown-note">Weights use USDA portions (e.g. one medium onion) and assumptions: about a quarter of frying oil is absorbed (at most 25 g per serving), bones are excluded from meat on the bone.</p>`;
    target.querySelectorAll("[data-nutrient]").forEach(button => {
      button.onclick = () => {
        paint(button.dataset.nutrient);
        target.querySelector(`[data-nutrient="${button.dataset.nutrient}"]`).focus();
      };
    });
  };
  paint("kcal");
}
