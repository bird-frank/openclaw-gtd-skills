let tasks = [];

function addTask() {
    const input = document.getElementById('newTask');
    const taskText = input.value.trim();
    
    if (taskText) {
        tasks.push({
            id: Date.now(),
            text: taskText,
            completed: false
        });
        input.value = '';
        renderTasks();
    }
}

function renderTasks() {
    const list = document.getElementById('taskList');
    list.innerHTML = tasks.map(task => `
        <li>
            <input type="checkbox" ${task.completed ? 'checked' : ''} 
                   onchange="toggleTask(${task.id})">
            <span style="${task.completed ? 'text-decoration: line-through' : ''}">
                ${task.text}
            </span>
            <button onclick="deleteTask(${task.id})" style="float: right; background: #e74c3c;">删除</button>
        </li>
    `).join('');
}

function toggleTask(id) {
    const task = tasks.find(t => t.id === id);
    if (task) {
        task.completed = !task.completed;
        renderTasks();
    }
}

function deleteTask(id) {
    tasks = tasks.filter(t => t.id !== id);
    renderTasks();
}

document.getElementById('newTask')?.addEventListener('keypress', function(e) {
    if (e.key === 'Enter') {
        addTask();
    }
});

console.log('GTD 网站应用已加载');