
const API_BASE_URL = "/api";

const incidentList = document.getElementById("incident-list");
const incidentForm = document.getElementById("incident-form");
const formSection = document.getElementById("incident-form-section");
const message = document.getElementById("message");

async function apiRequest(endpoint, options = {}) {
    const response = await fetch(`${API_BASE_URL}${endpoint}`, {
        headers: {
            "Content-Type": "application/json",
            ...options.headers
        },
        ...options
    });

    const data = await response.json().catch(() => ({}));

    if (!response.ok) {
        throw new Error(data.error || "Something went wrong");
    }

    return data;
}

function showMessage(text, type = "success") {
    message.textContent = text;
    message.className = `message ${type}`;
}

function updateSummary(incidents) {
    document.getElementById("total-count").textContent = incidents.length;

    document.getElementById("open-count").textContent =
        incidents.filter(item => item.status === "open").length;

    document.getElementById("progress-count").textContent =
        incidents.filter(item => item.status === "in_progress").length;

    document.getElementById("resolved-count").textContent =
        incidents.filter(item => item.status === "resolved").length;
}

function formatDate(date) {
    return new Date(date).toLocaleString();
}

function renderIncidents(incidents) {
    updateSummary(incidents);

    if (incidents.length === 0) {
        incidentList.innerHTML = `
            <tr>
                <td colspan="5" class="empty-state">
                    No incidents have been reported yet.
                </td>
            </tr>
        `;
        return;
    }

    incidentList.innerHTML = incidents.map(incident => `
        <tr>
            <td>
                <strong>${escapeHTML(incident.title)}</strong>
            </td>
            <td>
                <span class="severity severity-${incident.severity}">
                    ${incident.severity}
                </span>
            </td>
            <td>
                <span class="status status-${incident.status}">
                    ${incident.status.replace("_", " ")}
                </span>
            </td>
            <td>${formatDate(incident.created_at)}</td>
            <td>
                <select
                    class="action-select"
                    data-incident-id="${incident.id}"
                    aria-label="Update incident status"
                >
                    <option value="open" ${incident.status === "open" ? "selected" : ""}>
                        Open
                    </option>
                    <option value="in_progress" ${incident.status === "in_progress" ? "selected" : ""}>
                        In progress
                    </option>
                    <option value="resolved" ${incident.status === "resolved" ? "selected" : ""}>
                        Resolved
                    </option>
                </select>
            </td>
        </tr>
    `).join("");
}

function escapeHTML(value) {
    return String(value).replace(/[&<>"']/g, character => ({
        "&": "&amp;",
        "<": "&lt;",
        ">": "&gt;",
        '"': "&quot;",
        "'": "&#039;"
    })[character]);
}

async function loadIncidents() {
    incidentList.innerHTML = `
        <tr>
            <td colspan="5" class="empty-state">Loading incidents...</td>
        </tr>
    `;

    try {
        const incidents = await apiRequest("/incidents");
        renderIncidents(incidents);
    } catch (error) {
        incidentList.innerHTML = `
            <tr>
                <td colspan="5" class="empty-state">
                    Unable to load incidents.
                </td>
            </tr>
        `;
        showMessage(error.message, "error");
    }
}

document.getElementById("new-incident-button").addEventListener("click", () => {
    formSection.hidden = false;
    formSection.scrollIntoView({ behavior: "smooth" });
});

document.getElementById("close-form-button").addEventListener("click", () => {
    formSection.hidden = true;
});

document.getElementById("refresh-button").addEventListener("click", loadIncidents);

incidentForm.addEventListener("submit", async event => {
    event.preventDefault();

    const formData = new FormData(incidentForm);

    const incident = {
        title: formData.get("title"),
        description: formData.get("description"),
        severity: formData.get("severity")
    };

    try {
        await apiRequest("/incidents", {
            method: "POST",
            body: JSON.stringify(incident)
        });

        incidentForm.reset();
        formSection.hidden = true;

        showMessage("Incident reported successfully.");
        await loadIncidents();
    } catch (error) {
        showMessage(error.message, "error");
    }
});

incidentList.addEventListener("change", async event => {
    const select = event.target;

    if (!select.matches(".action-select")) {
        return;
    }

    const incidentId = select.dataset.incidentId;

    try {
        await apiRequest(`/incidents/${incidentId}/status`, {
            method: "PATCH",
            body: JSON.stringify({ status: select.value })
        });

        showMessage("Incident status updated successfully.");
        await loadIncidents();
    } catch (error) {
        showMessage(error.message, "error");
        await loadIncidents();
    }
});

loadIncidents();
