
/* ใส่ค่า Project URL และ anon/public key จาก Supabase Project Settings > API */
const SUPABASE_URL = "https://oqqfqisyvjroeuzusyni.supabase.co";
const SUPABASE_ANON_KEY = "sb_publishable_gcevF9tTAJ-R2z5YghwL5Q_WZsNdVhM";
const SUPABASE_BUCKET = "new-item-images";
const SUPABASE_TABLE = "feedback_submissions";

const supabaseConfigured =
  SUPABASE_URL.startsWith("https://") &&
  !SUPABASE_URL.includes("YOUR_") &&
  SUPABASE_ANON_KEY &&
  !SUPABASE_ANON_KEY.includes("YOUR_");

const supabaseClient = supabaseConfigured
  ? window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY)
  : null;

const toastHost = document.createElement("div");
toastHost.className = "z4-toast-host";
toastHost.setAttribute("aria-live", "polite");
document.body.appendChild(toastHost);
function showToast(message, type="success"){
  const node=document.createElement("div"); node.className="z4-toast "+type; node.textContent=String(message||"");
  toastHost.appendChild(node); window.setTimeout(()=>node.remove(),3500);
}
const form = document.getElementById("feedbackForm");
const modeFeedback = document.getElementById("modeFeedback");
const modeAddItem = document.getElementById("modeAddItem");
const feedbackTypeField = document.getElementById("feedbackTypeField");
const itemNameField = document.getElementById("itemNameField");
const itemStatsField = document.getElementById("itemStatsField");
const imageUploadField = document.getElementById("imageUploadField");
const itemNameInput = document.getElementById("itemName");
const itemCategoryField = document.getElementById("itemCategoryField");
const itemPartField = document.getElementById("itemPartField");
const itemLevelField = document.getElementById("itemLevelField");
const itemLevelSelect = document.getElementById("itemLevel");
const imageInput = document.getElementById("itemImages");
const messageInput = document.getElementById("feedbackMessage");
const messageLabel = document.getElementById("messageLabel");
const modeHelp = document.getElementById("modeHelp");
const submitButton = document.getElementById("submitButton");
const submitNote = document.getElementById("submitNote");
const statusBox = document.getElementById("feedbackStatus");
const imagePreview = document.getElementById("imagePreview");

const resultDialog = document.getElementById("submitResultDialog");
const resultTitle = document.getElementById("submitResultTitle");
const resultMessage = document.getElementById("submitResultMessage");
const resultDetail = document.getElementById("submitResultDetail");
const resultIcon = document.getElementById("submitResultIcon");
function showSubmitResult(success, detail = "") {
  resultDialog.classList.toggle("is-error", !success);
  resultIcon.textContent = success ? "✓" : "!";
  resultTitle.textContent = success ? "ส่งข้อมูลเรียบร้อยแล้ว" : "ส่งข้อมูลล้มเหลว!";
  resultMessage.textContent = success ? "ส่งข้อมูลเรียบร้อยแล้ว" : "ส่งข้อมูลล้มเหลว!";
  resultDetail.textContent = detail;
  resultDetail.hidden = !detail;
  if (resultDialog.showModal) {
    if (!resultDialog.open) resultDialog.showModal();
  } else {
    window.alert(resultTitle.textContent + (detail ? "\\n" + detail : ""));
  }
}
document.getElementById("submitResultClose").addEventListener("click",()=>resultDialog.close());
resultDialog.addEventListener("click",event=>{if(event.target===resultDialog)resultDialog.close();});


// Ability fields accept integers, except Cri and Cri Dmg which accept decimals.
const abilityInputs = Array.from(document.querySelectorAll("#itemStatsField input"));
const decimalAbilityIds = new Set(["statCri", "statCriDmg"]);
abilityInputs.forEach(input => {
  input.addEventListener("input", () => {
    if (decimalAbilityIds.has(input.id)) {
      let value = input.value.replace(/[^0-9.]/g, "");
      const dotIndex = value.indexOf(".");
      if (dotIndex !== -1) {
        value = value.slice(0, dotIndex + 1) + value.slice(dotIndex + 1).replace(/\./g, "");
      }
      input.value = value;
    } else {
      input.value = input.value.replace(/[^0-9]/g, "");
    }
  });
  input.addEventListener("blur", () => {
    let value = input.value.trim();
    if (value === "" || value === ".") value = "0";
    if (decimalAbilityIds.has(input.id)) {
      if (value.endsWith(".")) value = value.slice(0, -1) || "0";
      const numeric = Number(value);
      input.value = Number.isFinite(numeric) ? String(numeric) : "0";
    } else {
      const digits = value.replace(/[^0-9]/g, "");
      input.value = digits ? String(Number(digits)) : "0";
    }
  });
});

document.getElementById("clearItemStats").addEventListener("click", () => {
  abilityInputs.forEach(input => { input.value = "0"; });
  statusBox.textContent = "ล้างค่า Ability ทั้งหมดและตั้งกลับเป็น 0 แล้ว";
});


function currentMode() {
  return modeAddItem.checked ? "add_item" : "feedback";
}

function updateItemPartOptions(category) {
  const select = document.getElementById("itemPart");
  const prefix = category === "Normal" ? "nm_" : category === "DE" ? "de_" : "";
  const parts = [["hair","Hair"],["face","Face"],["top","Top"],["gloves","Gloves"],["pants","Pants"],["shoes","Shoes"],["accs","Accs"],["back","Back"],["ring","Ring"]];
  const previous = select.value;
  select.innerHTML = '<option value="" selected disabled>เลือกตำแหน่งไอเทม</option>' + parts.map(([key,label]) => `<option value="${prefix+key}">${label}</option>`).join("");
  if (parts.some(([key]) => prefix+key === previous)) select.value = previous;
}

function updateMode() {
  const addItem = currentMode() === "add_item";

  // ให้เลือกได้ครั้งละหนึ่งโหมด
  modeFeedback.checked = !addItem;
  modeAddItem.checked = addItem;

  feedbackTypeField.hidden = addItem;
  itemNameField.hidden = !addItem;
  itemCategoryField.hidden = !addItem;
  itemPartField.hidden = !addItem;
  const categoryValue = document.getElementById("itemCategory").value;
  const needsLevel = addItem && ["Normal","DE","Set"].includes(categoryValue);
  itemLevelField.hidden = !needsLevel;
  itemLevelSelect.required = needsLevel;
  if (!needsLevel) itemLevelSelect.value = "";
  const showAbility = addItem && ["Normal", "DE", "Set", "Orb", "Title"].includes(categoryValue);
  itemStatsField.hidden = !showAbility;
  abilityInputs.forEach(input => { input.required = showAbility; });
  imageUploadField.hidden = !addItem;

  document.getElementById("feedbackType").required = !addItem;
  itemNameInput.required = addItem;
  const categorySelect = document.getElementById("itemCategory");
  updateItemPartOptions(categorySelect.value);
  const partSelect = document.getElementById("itemPart");
  categorySelect.required = addItem;
  const needsPart = addItem && ["Normal","DE"].includes(categorySelect.value);
  itemPartField.hidden = !needsPart;
  partSelect.required = needsPart;
  if (!needsPart) partSelect.value = "";
  imageInput.required = addItem;

  messageLabel.textContent = addItem ? "รายละเอียดไอเทม / ข้อมูลเพิ่มเติม" : "รายละเอียดความคิดเห็น";
  messageInput.placeholder = addItem
    ? "ระบุรายละเอียดของไอเทม เช่น ประเภท ระดับ หรือค่าสเตตัส..."
    : "พิมพ์ความคิดเห็นหรือรายละเอียดที่ต้องการแจ้ง...";
  modeHelp.textContent = addItem
    ? "ส่งข้อมูลไอเทมใหม่ พร้อมแนบรูปภาพเพื่อให้ทีมงานตรวจสอบและนำไปเพิ่มในฐานข้อมูล"
    : "ส่งความคิดเห็น แจ้งปัญหาการใช้งาน หรือเสนอแนะฟีเจอร์ใหม่";
  submitButton.textContent = addItem ? "ส่งข้อมูลไอเทม" : "ส่งความคิดเห็น";
  submitNote.textContent = supabaseConfigured
    ? "ข้อมูลและรูปภาพจะถูกจัดเก็บไว้ใน Supabase"
    : "กรุณาตั้งค่า Supabase URL และ anon key ก่อนเปิดใช้งานส่งข้อมูลจริง";
  statusBox.textContent = "";
}

document.getElementById("itemCategory").addEventListener("change", () => {
  const category = document.getElementById("itemCategory").value;
  updateItemPartOptions(category);
  const needsPart = ["Normal","DE"].includes(category);
  itemPartField.hidden = !needsPart;
  const partSelect = document.getElementById("itemPart");
  partSelect.required = needsPart && currentMode() === "add_item";
  if (!needsPart) partSelect.value = "";
  const needsLevel = ["Normal","DE","Set"].includes(category) && currentMode() === "add_item";
  itemLevelField.hidden = !needsLevel;
  itemLevelSelect.required = needsLevel;
  if (!needsLevel) itemLevelSelect.value = "";
  const showAbility = currentMode() === "add_item" && ["Normal", "DE", "Set", "Orb", "Title"].includes(category);
  itemStatsField.hidden = !showAbility;
  abilityInputs.forEach(input => { input.required = showAbility; });
});

modeFeedback.addEventListener("change", () => {
  if (modeFeedback.checked) {
    modeAddItem.checked = false;
    updateMode();
  } else if (!modeAddItem.checked) {
    modeFeedback.checked = true;
  }
});
modeAddItem.addEventListener("change", () => {
  if (modeAddItem.checked) {
    modeFeedback.checked = false;
    updateMode();
  } else if (!modeFeedback.checked) {
    modeAddItem.checked = true;
  }
});

imageInput.addEventListener("change", () => {
  imagePreview.innerHTML = "";
  const files = Array.from(imageInput.files || []);
  files.forEach(file => {
    if (!file.type.startsWith("image/")) return;
    const img = document.createElement("img");
    img.alt = file.name;
    img.src = URL.createObjectURL(file);
    imagePreview.appendChild(img);
  });
});

async function uploadItemImages(files) {
  const uploadedPaths = [];
  for (const file of files) {
    if (!file.type.match(/^image\/(png|jpeg|webp|gif)$/)) {
      throw new Error("รองรับเฉพาะไฟล์ PNG, JPG, WEBP และ GIF");
    }
    if (file.size > 5 * 1024 * 1024) {
      throw new Error("ไฟล์ " + file.name + " มีขนาดเกิน 5 MB");
    }

    const safeName = file.name.replace(/[^a-zA-Z0-9._-]/g, "_");
    const filePath = "new-items/" + crypto.randomUUID() + "-" + safeName;
    const { error } = await supabaseClient.storage
      .from(SUPABASE_BUCKET)
      .upload(filePath, file, {
        cacheControl: "3600",
        upsert: false,
        contentType: file.type
      });

    if (error) throw error;
    uploadedPaths.push(filePath);
  }
  return uploadedPaths;
}

form.addEventListener("submit", async (event) => {
  event.preventDefault();
  statusBox.textContent = "";

  if (!supabaseClient) {
    const detail = "ยังไม่ได้เชื่อมต่อ Supabase: กรุณาตรวจสอบ Project URL และ Publishable Key";
    statusBox.textContent = detail;
    showToast(detail, "error");
    showToast(detail, "error");
    return;
  }

  const addItem = currentMode() === "add_item";
  const files = Array.from(imageInput.files || []);
  if (addItem) {
    const requiredCategory = document.getElementById("itemCategory").value;
    if (["Normal","DE"].includes(requiredCategory) && !itemLevelSelect.value) {
      showToast("กรุณาเลือก Level ของไอเทม", "error"); itemLevelSelect.focus(); return;
    }
    if (["Normal","DE"].includes(requiredCategory) && abilityInputs.some(input => input.value.trim() === "")) {
      showToast("กรุณากรอก Ability ให้ครบทุกช่อง (ใส่ 0 ได้หากไม่มีค่า)", "error");
      abilityInputs.find(input => input.value.trim() === "")?.focus(); return;
    }
    abilityInputs.forEach(input => {
      if (input.value.trim() === "" || input.value === ".") {
        input.value = "0";
      } else if (decimalAbilityIds.has(input.id)) {
        const value = input.value.replace(/[^0-9.]/g, "");
        const firstDot = value.indexOf(".");
        input.value = firstDot === -1
          ? value
          : value.slice(0, firstDot + 1) + value.slice(firstDot + 1).replace(/\./g, "");
        if (input.value.endsWith(".")) input.value = input.value.slice(0, -1) || "0";
      } else {
        input.value = input.value.replace(/[^0-9]/g, "") || "0";
      }
    });
  }

  if (addItem && files.length === 0) {
    const detail = "กรุณาแนบรูปภาพไอเทมอย่างน้อย 1 รูป";
    statusBox.textContent = detail;
    showToast(detail, "error");
    return;
  }

  submitButton.disabled = true;
  submitButton.textContent = addItem ? "กำลังอัปโหลดและส่งข้อมูล..." : "กำลังส่งความคิดเห็น...";

  let uploadedPaths = [];
  try {
    // Server-side content moderation runs before any image is uploaded to Storage.
    const moderationText = [
      document.getElementById("feedbackName").value,
      document.getElementById("feedbackEmail").value,
      addItem ? itemNameInput.value : document.getElementById("feedbackType").value,
      messageInput.value
    ].filter(Boolean).join("\n");
    const imageData = addItem ? await Promise.all(files.map(file => new Promise((resolve,reject) => {
      const reader = new FileReader(); reader.onload = () => resolve(reader.result); reader.onerror = () => reject(new Error("อ่านไฟล์ภาพไม่สำเร็จ")); reader.readAsDataURL(file);
    }))) : [];
    const { data: moderation, error: moderationError } = await supabaseClient.functions.invoke("z4-content-moderation", {
      body: { text: moderationText, images: imageData }
    });
    if (moderationError) throw new Error("ตรวจสอบเนื้อหาไม่สำเร็จ: " + moderationError.message);
    if (moderation?.decision === "blocked") throw new Error(moderation.reason || "เนื้อหาไม่ผ่านการตรวจสอบ กรุณาแก้ไขก่อนส่ง");
    if (moderation?.decision !== "passed" && moderation?.decision !== "review") throw new Error(moderation?.error || "ไม่สามารถยืนยันผลการตรวจสอบเนื้อหาได้");
    if (addItem) {
      const category = document.getElementById("itemCategory").value;
      const itemName = itemNameInput.value.trim();
      if (["Normal","DE"].includes(category) && !itemLevelSelect.value) {
        showToast("กรุณาเลือก Level ของไอเทม", "error"); itemLevelSelect.focus(); return;
      }
      if (itemName) {
        const itemCategory = document.getElementById("itemCategory").value;
        const itemPart = ["Normal", "DE"].includes(itemCategory)
          ? document.getElementById("itemPart").value
          : null;

        // Duplicate rule: same normalized name + same Category + same Item Part.
        // The same name is allowed in a different Category or Item Part.
        let duplicateQuery = supabaseClient
          .from("items")
          .select("id,name,category,item_part")
          .ilike("name", itemName)
          .eq("category", itemCategory);

        duplicateQuery = itemPart
          ? duplicateQuery.eq("item_part", itemPart)
          : duplicateQuery.is("item_part", null);

        const { data: existingItems, error: duplicateCheckError } =
          await duplicateQuery.limit(1);

        if (duplicateCheckError) throw duplicateCheckError;
        if (existingItems && existingItems.length) {
          showToast(
            "มีไอเทมชื่อนี้อยู่แล้วใน Category และ Item Part นี้ กรุณาใช้ชื่ออื่น",
            "error"
          );
          itemNameInput.focus(); return;
        }
      }
    }
    if (addItem) uploadedPaths = await uploadItemImages(files);

    const payload = {
      submission_type: addItem ? "add_item" : "feedback",
      name: document.getElementById("feedbackName").value.trim() || null,
      email: document.getElementById("feedbackEmail").value.trim() || null,
      feedback_type: addItem ? null : document.getElementById("feedbackType").value,
      item_name: addItem ? itemNameInput.value.trim() : null,
      category: addItem ? document.getElementById("itemCategory").value : null,
      level: addItem && ["Normal","DE","Set"].includes(document.getElementById("itemCategory").value)
        ? itemLevelSelect.value : null,
      title: addItem && ["Title","Set"].includes(document.getElementById("itemCategory").value)
        ? itemNameInput.value.trim() : null,
      item_part: addItem && ["Normal","DE"].includes(document.getElementById("itemCategory").value)
        ? (document.getElementById("itemPart").value || null) : null,
      message: messageInput.value.trim(),
      image_paths: uploadedPaths,
      moderation_status: moderation?.decision === "review" ? "review" : "passed",
      moderation_reason: moderation?.decision === "review" ? (moderation.reason || "ต้องตรวจสอบโดย Admin") : null,
      moderation_checked_at: new Date().toISOString(),
      hit_atk: ["Normal", "DE", "Set", "Orb", "Title"].includes(document.getElementById("itemCategory").value) ? Number(document.getElementById("statHitAtk").value || 0) : 0,
      grip_atk: ["Normal", "DE", "Set", "Orb", "Title"].includes(document.getElementById("itemCategory").value) ? Number(document.getElementById("statGripAtk").value || 0) : 0,
      team_atk: ["Normal", "DE", "Set", "Orb", "Title"].includes(document.getElementById("itemCategory").value) ? Number(document.getElementById("statTeamAtk").value || 0) : 0,
      double_atk: ["Normal", "DE", "Set", "Orb", "Title"].includes(document.getElementById("itemCategory").value) ? Number(document.getElementById("statDoubleAtk").value || 0) : 0,
      special_atk: ["Normal", "DE", "Set", "Orb", "Title"].includes(document.getElementById("itemCategory").value) ? Number(document.getElementById("statSpecialAtk").value || 0) : 0,
      hit_def: ["Normal", "DE", "Set", "Orb", "Title"].includes(document.getElementById("itemCategory").value) ? Number(document.getElementById("statHitDef").value || 0) : 0,
      grip_def: ["Normal", "DE", "Set", "Orb", "Title"].includes(document.getElementById("itemCategory").value) ? Number(document.getElementById("statGripDef").value || 0) : 0,
      team_def: ["Normal", "DE", "Set", "Orb", "Title"].includes(document.getElementById("itemCategory").value) ? Number(document.getElementById("statTeamDef").value || 0) : 0,
      double_def: ["Normal", "DE", "Set", "Orb", "Title"].includes(document.getElementById("itemCategory").value) ? Number(document.getElementById("statDoubleDef").value || 0) : 0,
      special_def: ["Normal", "DE", "Set", "Orb", "Title"].includes(document.getElementById("itemCategory").value) ? Number(document.getElementById("statSpecialDef").value || 0) : 0,
      hp: ["Normal", "DE", "Set", "Orb", "Title"].includes(document.getElementById("itemCategory").value) ? Number(document.getElementById("statHp").value || 0) : 0,
      sp: ["Normal", "DE", "Set", "Orb", "Title"].includes(document.getElementById("itemCategory").value) ? Number(document.getElementById("statSp").value || 0) : 0,
      cri: ["Normal", "DE", "Set", "Orb", "Title"].includes(document.getElementById("itemCategory").value) ? Number(document.getElementById("statCri").value || 0) : 0,
      cri_dmg: ["Normal", "DE", "Set", "Orb", "Title"].includes(document.getElementById("itemCategory").value) ? Number(document.getElementById("statCriDmg").value || 0) : 0
    };

    const { error } = await supabaseClient.from(SUPABASE_TABLE).insert(payload);
    if (error) throw error;

    form.reset();
    abilityInputs.forEach(input => { input.value = "0"; });
    imagePreview.innerHTML = "";
    modeFeedback.checked = false;
    modeAddItem.checked = true;
    statusBox.textContent = "";
    updateMode();
    showToast(moderation?.decision === "review" ? "ส่งข้อมูลแล้ว และรอ Admin ตรวจสอบ" : "ส่งข้อมูลเรียบร้อยแล้ว", "success");
  } catch (error) {
    console.error("Supabase submission error:", error);
    const detail = error && error.message ? error.message : String(error || "ไม่ทราบสาเหตุ");
    statusBox.textContent = "ส่งข้อมูลล้มเหลว! " + detail;
    showToast(detail, "error");
  } finally {
    submitButton.disabled = false;
    updateMode();
  }
});

updateMode();
