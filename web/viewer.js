// Input, selection and presentation only. auditCSV is the compiled MoonBit export.
const $ = id => document.getElementById(id);
const text = (id, value) => { $(id).textContent = value; };
const m = mm => (mm / 1000).toFixed(3);
const range = p => m(p.from_mm) + " – " + m(p.to_mm);
const tone = p => ["gap","clear","overlap"][Math.min(p.layers.length, 2)];
const needsReview = r => r.coverage.gap_mm + r.coverage.overlap_mm > 0;
const firstIssue = items => Math.max(0, items.findIndex(needsReview));
const maxBytes = 4_000_000;
const short = (s, limit=60) => [...s].length > limit ? [...s].slice(0, limit).join("") + "…" : s;
const description = p => !p.layers.length ? "缺层" :
  (p.layers.length > 1 ? "重叠 · " : "") +
  p.layers.slice(0, 3).map(l => l.label).join("、") +
  (p.layers.length > 3 ? " 等 " + p.layers.length + " 层" : "");
function add(parent, tag, className, content) {
  const e = document.createElement(tag);
  if (className) e.className = className;
  if (content !== undefined) e.textContent = content;
  parent.append(e);
  return e;
}
const problems = {
  empty_table:"表格为空，请添加表头和至少一条记录。",
  column_count:"字段数与表头不一致。包含逗号的字段请加双引号。",
  bad_quotes:"双引号未正确配对，请检查这一条记录。",
  bad_header:"需要孔号、终孔深度、类别、名称、起深、止深共六列，或对应的英文表头。",
  duplicate_column:"同一字段出现多次，检查中英文列名是否重复。",
  invalid_utf8:"文件并非有效的 UTF-8 文本，请另存为 UTF-8 CSV。",
  csv_limit:"文件限 4,000,000 字节，单字段限 512 字节。请按整孔分批处理。",
  read_failed:"无法读取本地文件，请重新选择。",
  bad_csv:"无法读入这种 CSV 格式。",
  bad_kind:"类别应为分层或取样，也可以写 rock 或 sample。",
  bad_metres:"请输入 0 至 999999.999 的十进制米数，小数点后最多三位，不带单位。",
  invalid_hole:"孔号不能为空。", invalid_label:"名称不能为空。",
  invalid_depth:"终孔深度必须大于零。",
  depth_mismatch:"同一孔记录了不同的终孔深度。",
  invalid_range:"起深应不小于零且严格小于止深。",
  past_end:"止深不能超过终孔深度。",
  duplicate_sample:"同一孔内的样品编号重复。",
  work_limit:"分段和原始行引用合计超过 250,000 项，请检查重复分层或按整孔拆分。"
};
const fields = {hole:"孔号",depth_m:"终孔深度",kind:"类别",label:"名称",from_m:"起深",to_m:"止深"};
let source = "", report, hole, current, page, ticket = 0;
function edit(line) {
  ticket++;
  const area = $("data");
  area.value = source;
  $("editor").showModal();
  area.focus();
  text("editorHint", line ? "已定位第 " + line + " 行" : "仅修改本次分析，不写回原文件");
  if (!line) { area.setSelectionRange(0,0); area.scrollTop=0; return; }
  const rows = area.value.split("\n");
  const start = line > 1 ? rows.slice(0, line-1).join("\n").length + 1 : 0;
  area.setSelectionRange(start, start + (rows[line-1]?.length || 0));
  area.scrollTop = Math.max(0,(line-3)*24);
}
function lineLink(parent, n) {
  const btn = add(parent, "button", "line", "#" + n);
  btn.setAttribute("aria-label","查看第 " + n + " 行");
  btn.onclick = () => edit(n);
}
function show(data, name, failure) {
  ticket++;
  source = data;
  text("fileName", name);
  if (new TextEncoder().encode(data).length > maxBytes) failure = "csv_limit";
  report = failure ? {status:"invalid", holes:[], errors:[{code:failure}]} : JSON.parse(auditCSV(data));
  const bad = report.status === "invalid";
  $("save").disabled = bad;
  $("workspace").hidden = bad;
  $("faults").hidden = !bad;
  for (const id of ["errorRows","holes","windows","parts","log","ribbon"]) $(id).replaceChildren();
  current = hole = null;
  if (bad) {
    text("counts",report.errors.length + " 项输入问题 · 暂停分析");
    for (const e of report.errors.slice(0, 80)) {
      const row = add($("errorRows"),"p");
      if (e.line) lineLink(row,e.line);
      if (e.other_line) { row.append("对照 "); lineLink(row,e.other_line); }
      row.append((fields[e.field] ? fields[e.field] + " · " : "") + (problems[e.code] || e.code));
    }
    if (report.errors.length > 80) add($("errorRows"),"p","","先显示 80 项，请修正后再次校验。");
    return;
  }
  const holes = report.holes;
  const count = holes.reduce((n,h) => n + h.samples.length, 0);
  const review = holes.filter(needsReview).length;
  text("counts",holes.length + " 个钻孔　/　" + count + " 件样品　/　" +
    (review ? review + " 个钻孔待复核" : "分层连续，无重叠"));
  const options = document.createDocumentFragment();
  holes.forEach((h,i) => options.append(new Option(short(h.hole) + (needsReview(h) ? " · 待复核" : ""),i)));
  $("holes").append(options);
  $("holes").selectedIndex = firstIssue(holes);
  chooseHole();
}
function chooseHole() {
  hole = report.holes[$("holes").selectedIndex];
  $("holes").title = hole.hole;
  text("depth","终孔 " + m(hole.depth_mm) + " m");
  const windows = $("windows");
  windows.replaceChildren(new Option("全孔","all"));
  const options = document.createDocumentFragment();
  hole.samples.forEach((s,i) => options.append(new Option("样品 " + short(s.label) +
    (needsReview(s) ? " · 待复核" : ""), i)));
  windows.append(options);
  const s = hole.samples.findIndex(needsReview);
  windows.selectedIndex = s === -1 ? 0 : s+1;
  chooseWindow();
}
function drawLog() {
  const log = $("log"), depth = hole.depth_mm;
  log.replaceChildren();
  const pc = d => (100 * d / depth) + "%";
  const ticks = Math.min(depth, 5);
  for (let i=0;i<=ticks;i++) {
    const mm = Math.round(depth*i/ticks);
    const tick = add(log,"div","tick");
    tick.style.top = pc(mm);
    add(tick,"span","",String(mm/1000));
  }
  const rail = add(log,"div","rail"), palette = ["#9cbeba","#d5b995","#90a4b3","#abbb8e","#b6a6be","#d3c89e"];
  const colors = new Map();
  const colorFor = p => {
    if (p.layers.length !== 1) return tone(p)==="gap" ? "#e5b55d" : "#ce684c";
    const label = p.layers[0].label;
    if (!colors.has(label)) colors.set(label,palette[colors.size%palette.length]);
    return colors.get(label);
  };
  // At high density use a single drawing surface instead of tens of thousands of nodes.
  let ctx;
  if (hole.spans.length > 500) {
    const canvas = add(rail,"canvas");
    canvas.width=134; canvas.height=1200;
    canvas.style.cssText="width:100%;height:100%";
    ctx = canvas.getContext("2d");
  }
  // Reserve space for defects before ordinary rock names. Very thin bands
  // stay at true scale, with all exact boundaries in the table.
  const labelPositions = [];
  const visible = new Set();
  for (const issue of [true, false]) {
    for (const p of hole.spans) {
      if ((p.layers.length !== 1) !== issue) continue;
      const mid = (p.from_mm+p.to_mm)/2/depth;
      if (!labelPositions.some(x => Math.abs(x-mid)<.055)) {
        visible.add(p);
        labelPositions.push(mid);
      }
    }
  }
  log.classList.toggle("wide", depth>999999);
  for (const p of hole.spans) {
    const height = p.to_mm-p.from_mm;
    const mid = (p.to_mm+p.from_mm)/2;
    const type = tone(p);
    const color = colorFor(p);
    if (ctx) {
      ctx.fillStyle=color;
      ctx.fillRect(0,1200*p.from_mm/depth,134,1200*height/depth);
    } else {
      const block = add(rail,"div","rock " + type);
      block.style.top = pc(p.from_mm);
      block.style.height = pc(height);
      if (type === "clear") block.style.backgroundColor=color;
      block.title = range(p) + " m · " + short(description(p));
      block.onpointerenter = () => block.classList.add("focused");
      block.onpointerleave = () => block.classList.remove("focused");
    }
    if (visible.has(p)) {
      const tag = add(log,"div","tag " + type);
      tag.style.top = pc(mid);
      const label = description(p);
      add(tag,"span",type === "clear" ? "" : "dot " + type, short(label,45));
      tag.title = label;
    }
  }
  const marker = add(log,"div","marker");
  marker.style.top=pc(current.from_mm); marker.style.height=pc(current.to_mm-current.from_mm);
  marker.title = "当前选区 " + range(current) + " m";
  log.setAttribute("aria-label","全孔共 " + hole.spans.length + " 段，括号标出 " + marker.title);
  text("holeState","全孔缺层 " + m(hole.coverage.gap_mm) + " m · 重叠 " + m(hole.coverage.overlap_mm) + " m");
}
function chooseWindow() {
  const choice = $("windows").selectedIndex;
  current = choice === 0 ? {from_mm:0,to_mm:hole.depth_mm,coverage:hole.coverage,parts:hole.spans} : hole.samples[choice-1];
  $("windows").title = current.label || "全孔";
  const length = current.to_mm-current.from_mm;
  text("range",range(current) + " m");
  text("length",short(hole.hole,24) + "　/　" + (choice ? "样长 " : "孔深 ") + m(length) + " m　/　" + current.parts.length + " 个区间　");
  if (current.line) lineLink($("length"),current.line);
  text("state",needsReview(current) ? "待复核" : "覆盖完整");
  $("state").className = needsReview(current) ? "review" : "";
  $("ribbon").replaceChildren();
  for (const k of ["clear","gap","overlap"]) {
    const n = current.coverage[k+"_mm"];
    text(k,m(n));
    if (n) add($("ribbon"),"div",k).style.width=(100*n/length)+"%";
  }
  page=0;
  $("parts").replaceChildren();
  $("parts").closest(".tablebox").scrollTo(0,0);
  more();
  drawLog();
}
function more() {
  const next = current.parts.slice(page,page+50);
  for (const p of next) {
    const row = add($("parts"),"tr",tone(p));
    add(row,"td","",range(p));
    add(row,"td","",m(p.to_mm-p.from_mm));
    add(add(row,"td"),"span","dot " + tone(p),description(p));
    const lines=add(row,"td");
    for (const layer of p.layers.slice(0,5)) lineLink(lines,layer.line);
    if (p.layers.length === 0) lines.append("—");
    if (p.layers.length > 5) lines.append("共 " + p.layers.length + " 行，详见 JSON");
  }
  page+=next.length;
  $("more").hidden=page>=current.parts.length;
}
$("open").onclick=()=>$("pick").click();
$("pick").onchange=async e=>{
  const file=e.target.files[0];
  if (!file) return;
  e.target.value="";
  const id=++ticket;
  if (file.size>maxBytes) return show("",file.name,"csv_limit");
  let data;
  try { data=await file.arrayBuffer(); }
  catch { if (id===ticket) show("",file.name,"read_failed"); return; }
  if (id!==ticket) return;
  let value;
  try { value=new TextDecoder("utf-8",{fatal:true,ignoreBOM:true}).decode(data); }
  catch { return show("",file.name,"invalid_utf8"); }
  show(value,file.name);
};
$("edit").onclick=()=>edit(0);
$("close").onclick=()=>$("editor").close();
$("data").oninput=()=>text("editorHint","编辑尚未应用");
$("apply").onclick=()=>{
  const value=$("data").value;
  $("editor").close();
  show(value,"编辑中的编录表");
};
$("editor").onclose=()=>{ $("data").value=""; };
$("sampleData").onclick=()=>show(sampleCSV,"模拟编录表");
$("holes").onchange=chooseHole;
$("windows").onchange=chooseWindow;
$("full").onclick=()=>{ $("windows").selectedIndex=0; chooseWindow(); };
$("more").onclick=more;
$("save").onclick=()=>{
  if (!report || report.status==="invalid") return;
  const link=document.createElement("a");
  const url=URL.createObjectURL(new Blob([JSON.stringify(report)],{type:"application/json"}));
  link.href=url; link.download="drillcheck.json"; link.click();
  setTimeout(()=>URL.revokeObjectURL(url),1000);
};
show(sampleCSV,"模拟编录表");
