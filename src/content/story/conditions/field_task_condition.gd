class_name FieldTaskCondition
extends ConditionDef
## True when the player has done [member task] at least [member amount] times (FieldTasks counts
## them). In a project's "requires" it is what the project asks the player to do first: the Lab
## shows it with its progress, and the project cannot start until then.
## Bible: docs/content/research-and-progression.md section 10 ("Something to do first")

## One of FieldTasks.TASKS.
@export var task: StringName = &""
## How many times.
@export var amount: int = 1


## Returns the task's own key: &"COND_TASK_COLLAPSES".
func reason_key() -> StringName:
	return StringName("COND_TASK_" + String(task).to_upper())
