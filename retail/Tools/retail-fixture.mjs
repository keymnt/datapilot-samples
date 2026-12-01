import { mkdir, writeFile } from "node:fs/promises";
import { join } from "node:path";

const cube = [
  ["west", "electronics", "returning", 210000, 210, 180000, 180],
  ["west", "electronics", "new",        40000,  40,  30000,  30],
  ["west", "home",        "returning", 155000, 155, 140000, 140],
  ["west", "home",        "new",        95000,  95,  60000,  60],
  ["east", "electronics", "returning", 100000, 100,  95000,  95],
  ["east", "electronics", "new",        50000,  50,  35000,  35],
  ["east", "home",        "returning", 235000, 235, 215000, 215],
  ["east", "home",        "new",       115000, 115, 125000, 145]
];

const pad = (number, width = 2) => String(number).padStart(width, "0");
const ids = (cohort, count) =>
  Array.from({ length: count }, (_, i) => "c-" + cohort + "-" + pad(i + 1, 3));
const split = (total, count, index) =>
  Math.floor(total / count) + (index < total % count ? 1 : 0);

export function buildFixture() {
  const legacy = ids("l", 75);
  const augNew = ids("a", 25);
  const sepNew = ids("s", 15);
  const cohorts = [
    [legacy, "legacy"], [augNew, "aug-new"], [sepNew, "sep-new"]
  ];
  const products = [
    { ProductID: "sku-e100", ProductName: "Electronics Core",
      CategoryID: "electronics", CategoryName: "Electronics", StandardUnitCostCents: 10000 },
    { ProductID: "sku-h100", ProductName: "Home Core",
      CategoryID: "home", CategoryName: "Home", StandardUnitCostCents: 5000 }
  ];
  const regions = [
    { RegionID: "west", RegionName: "West Region", CountryCode: "US" },
    { RegionID: "east", RegionName: "East Region", CountryCode: "US" }
  ];
  const first = new Map();
  const orders = [];
  for (let month = 4; month <= 9; ++month) {
    const monthKey = "2026-" + pad(month);
    const cursor = { returning: 0, new: 0 };
    const pool = month < 8
      ? { returning: legacy }
      : month === 8
        ? { returning: legacy, new: augNew }
        : { returning: [...legacy.slice(0, 55), ...augNew.slice(0, 15)], new: sepNew };
    const cells = month >= 8 ? cube
      : cube.filter((_, i) => i % 2 === 0).map((cell, i) =>
        [cell[0], cell[1], "returning", cell[3] + cube[2*i+1][3], cell[4] + cube[2*i+1][4]]);
    for (const [region, category, segment, augRevenue, augCount, sepRevenue, sepCount] of cells) {
      const count = month === 9 ? sepCount : augCount;
      const netCents = 100 * (month === 9 ? sepRevenue : augRevenue);
      const cogsCents = netCents * (month === 9 ? 75 : 70) / 100;
      const sku = products.find(product => product.CategoryID === category);
      for (let i = 0; i < count; ++i) {
        const customer = pool[segment][cursor[segment]++ % pool[segment].length];
        const date = monthKey + "-" + pad((i % 28) + 1);
        if (!first.has(customer) || date < first.get(customer)) first.set(customer, date);
        const id = ["o", monthKey, region, category, segment, pad(i + 1, 3)].join("-");
        for (let line = 0; line < 2; ++line) {
          const index = 2 * i + line;
          const discount = 1000;
          const refunded = index % 37 === 36;
          const refund = refunded ? 500 : 0;
          const reversal = refunded ? 300 : 0;
          orders.push({
            OrderLineID: id + "-" + (line + 1), OrderID: id, LineNumber: line + 1,
            CustomerID: customer, ProductID: sku.ProductID, RegionID: region,
            OrderDate: date, OrderStatus: "fulfilled", Channel: i % 2 ? "store" : "online",
            Quantity: 2, ReturnedQuantity: refunded ? 1 : 0, Currency: "USD",
            GrossSalesCents: split(netCents, 2 * count, index) + discount + refund,
            DiscountCents: discount, RefundCents: refund,
            CostCents: split(cogsCents, 2 * count, index) + reversal,
            CostReversalCents: reversal
          });
        }
      }
    }
  }
  const customers = cohorts.flatMap(([members, cohort]) => members.map(customer => ({
    CustomerID: customer, FirstOrderDate: first.get(customer), CohortCode: cohort
  })));
  const monthEnds = ["2026-03-31", "2026-04-30", "2026-05-31", "2026-06-30",
    "2026-07-31", "2026-08-31", "2026-09-30"];
  const inventory = monthEnds.flatMap((date, monthIndex) => {
    const values = monthIndex < 5 ? [100000, 100000, 125000, 125000]
      : monthIndex === 5 ? [130000, 130000, 150000, 140000]
        : [200000, 140000, 160000, 150000];
    return products.flatMap((product, p) => regions.map((region, r) => {
      const value = values[2 * p + r] * 100;
      const cost = product.StandardUnitCostCents;
      if (value % cost !== 0) throw new Error("Invalid inventory valuation");
      return {
        SnapshotDate: date, ProductID: product.ProductID, RegionID: region.RegionID,
        OnHandQuantity: value / cost, UnitCostCents: cost,
        InventoryValueCents: value, Currency: "USD"
      };
    }));
  });
  return { Orders: orders, Customers: customers, Products: products,
    Regions: regions, InventorySnapshots: inventory };
}

export async function writeFixture(outputDir) {
  const csvNames = {
    Orders: "orders.csv", Customers: "customers.csv", Products: "products.csv",
    Regions: "regions.csv", InventorySnapshots: "inventory-snapshots.csv"
  };
  const quote = value => {
    if (value === undefined || value === null) throw new Error("Missing required value");
    const str = String(value);
    return /[",\r\n]/.test(str) ? '"' + str.replaceAll('"', '""') + '"' : str;
  };
  await mkdir(outputDir, { recursive: true });
  for (const [table, rows] of Object.entries(buildFixture())) {
    const fields = Object.keys(rows[0]);
    const lines = [fields.join(","), ...rows.map(row => fields.map(f => quote(row[f])).join(","))];
    await writeFile(join(outputDir, csvNames[table]), lines.join("\n") + "\n", "utf8");
  }
}
