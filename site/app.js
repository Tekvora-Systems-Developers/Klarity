(() => {
  const views = {
    today: {
      title: "Today",
      sub: "Interactive preview — click tasks to check them off",
      tasks: [
        { id: 1, text: "Review Q1 product roadmap in Klarity", tag: "Work", done: false },
        { id: 2, text: "Ship Universal macOS DMG release", tag: "Release", done: true },
        { id: 3, text: "Pin Desktop Widget for sprint goals", tag: "⌘⇧W", done: false },
        { id: 4, text: "Finalize white-theme landing page", tag: "Design", done: true }
      ]
    },
    upcoming: {
      title: "Upcoming",
      sub: "Scheduled tasks across the next 7 days",
      tasks: [
        { id: 10, text: "Publish Klarity v1.0.0 release notes", tag: "Tomorrow", done: false },
        { id: 11, text: "Test Intel & Apple Silicon notarization", tag: "Thu", done: false },
        { id: 12, text: "Backup local SQLite vault", tag: "Fri", done: true }
      ]
    },
    anytime: {
      title: "Anytime",
      sub: "Unscheduled backlog ready when you are",
      tasks: [
        { id: 20, text: "Add custom keyboard shortcut cheatsheet", tag: "Docs", done: false },
        { id: 21, text: "Explore Slim Mode for focused writing", tag: "⌘\\", done: false },
        { id: 22, text: "Organize Areas by client & personal", tag: "Areas", done: true }
      ]
    },
    launch: {
      title: "Klarity v1.0 Launch",
      sub: "Project • Live Pie Progress updates as you complete tasks",
      tasks: [
        { id: 30, text: "Compile arm64 & x86_64 binaries", tag: "Build", done: true },
        { id: 31, text: "Deploy landing page to Cloudflare Pages", tag: "Deploy", done: true },
        { id: 32, text: "Open Launch Sale ($19 one-time)", tag: "Sale", done: false },
        { id: 33, text: "Announce on GitHub Releases", tag: "Launch", done: false }
      ]
    },
    design: {
      title: "Website Refresh",
      sub: "Project • White-theme showcase",
      tasks: [
        { id: 40, text: "Polish crisp hairline borders", tag: "UI", done: true },
        { id: 41, text: "Add Apple Silicon & Intel DMG links", tag: "Links", done: true },
        { id: 42, text: "Verify responsive mobile layout", tag: "QA", done: true },
        { id: 43, text: "Publish final build", tag: "Live", done: false }
      ]
    }
  };

  let activeView = "today";

  const previewWindow = document.getElementById("interactiveWindow");
  const sidebarItems = document.querySelectorAll(".sidebar-item[data-view]");
  const detailTitle = document.getElementById("detailTitle");
  const detailSub = document.getElementById("detailSub");
  const previewWindowTitle = document.getElementById("previewWindowTitle");
  const taskList = document.getElementById("previewTaskList");
  const detailPie = document.getElementById("detailPie");
  const sidebarPie = document.getElementById("sidebarPie");
  const countToday = document.getElementById("countToday");
  const countLaunch = document.getElementById("countLaunch");
  const toggleSlimBtn = document.getElementById("toggleSlimBtn");
  const addPreviewTaskBtn = document.getElementById("addPreviewTaskBtn");
  const quickAddRow = document.getElementById("quickAddRow");
  const quickAddInput = document.getElementById("quickAddInput");
  const quickAddSave = document.getElementById("quickAddSave");

  function renderView() {
    const view = views[activeView];
    detailTitle.textContent = view.title;
    detailSub.textContent = view.sub;
    previewWindowTitle.textContent = view.title;

    const total = view.tasks.length;
    const done = view.tasks.filter((t) => t.done).length;
    const pct = total ? Math.round((done / total) * 100) : 0;
    detailPie.style.setProperty("--p", `${pct}%`);

    const launchTotal = views.launch.tasks.length;
    const launchDone = views.launch.tasks.filter((t) => t.done).length;
    sidebarPie.style.setProperty("--p", `${Math.round((launchDone / launchTotal) * 100)}%`);
    countLaunch.textContent = `${launchDone}/${launchTotal}`;
    countToday.textContent = String(views.today.tasks.filter((t) => !t.done).length);

    taskList.innerHTML = "";
    view.tasks.forEach((task) => {
      const li = document.createElement("li");
      li.className = `task-row${task.done ? " done" : ""}`;
      li.innerHTML = `
        <span class="task-check">${task.done ? "✓" : ""}</span>
        <span class="task-text"></span>
        <span class="task-tag"></span>
      `;
      li.querySelector(".task-text").textContent = task.text;
      li.querySelector(".task-tag").textContent = task.tag;
      li.addEventListener("click", () => {
        task.done = !task.done;
        renderView();
      });
      taskList.appendChild(li);
    });
  }

  sidebarItems.forEach((btn) => {
    btn.addEventListener("click", () => {
      sidebarItems.forEach((b) => b.classList.remove("active"));
      btn.classList.add("active");
      activeView = btn.dataset.view;
      renderView();
    });
  });

  toggleSlimBtn.addEventListener("click", () => {
    previewWindow.classList.toggle("slim-mode");
  });

  addPreviewTaskBtn.addEventListener("click", () => {
    quickAddRow.hidden = !quickAddRow.hidden;
    if (!quickAddRow.hidden) {
      quickAddInput.focus();
    }
  });

  function addTaskFromInput() {
    const val = quickAddInput.value.trim();
    if (!val) return;
    views[activeView].tasks.unshift({
      id: Date.now(),
      text: val,
      tag: "New",
      done: false
    });
    quickAddInput.value = "";
    quickAddRow.hidden = true;
    renderView();
  }

  quickAddSave.addEventListener("click", addTaskFromInput);
  quickAddInput.addEventListener("keydown", (e) => {
    if (e.key === "Enter") addTaskFromInput();
  });

  renderView();

  // Purchase Modal
  const modal = document.getElementById("purchaseModal");
  const openBtns = document.querySelectorAll("[data-open-purchase]");
  const closeModalBtn = document.getElementById("closeModalBtn");
  const selectedPlanLabel = document.getElementById("selectedPlanLabel");
  const confirmPurchaseBtn = document.getElementById("confirmPurchaseBtn");
  const modalArchSelect = document.getElementById("modalArchSelect");
  const modalEmailInput = document.getElementById("modalEmailInput");
  const licenseResult = document.getElementById("licenseResult");
  const licenseKeyOut = document.getElementById("licenseKeyOut");
  const modalDirectDownload = document.getElementById("modalDirectDownload");

  function openModal(plan) {
    selectedPlanLabel.textContent = plan || "Personal ($19)";
    licenseResult.hidden = true;
    modal.hidden = false;
    modal.setAttribute("aria-hidden", "false");
  }

  function closeModal() {
    modal.hidden = true;
    modal.setAttribute("aria-hidden", "true");
  }

  openBtns.forEach((btn) => {
    btn.addEventListener("click", () => openModal(btn.dataset.plan));
  });

  closeModalBtn.addEventListener("click", closeModal);
  modal.addEventListener("click", (e) => {
    if (e.target === modal) closeModal();
  });

  confirmPurchaseBtn.addEventListener("click", () => {
    const email = modalEmailInput.value.trim();
    if (!email || !email.includes("@")) {
      modalEmailInput.focus();
      modalEmailInput.placeholder = "Please enter a valid email address";
      return;
    }
    const seg = () => Math.random().toString(36).substring(2, 6).toUpperCase();
    licenseKeyOut.textContent = `KLR1-TEKV-${seg()}-${seg()}`;
    modalDirectDownload.href = modalArchSelect.value;
    licenseResult.hidden = false;
  });
})();
