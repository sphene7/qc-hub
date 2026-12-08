"""送检科室名称防呆：部门表 ↔ 代码表课室 / 送检单 / 权限范围 按同名字符串对齐。"""

from __future__ import annotations

from typing import Any

from sqlalchemy.orm import Session

from .logutil import log
from .models import Department, Project, ProjectMember, SamplingException, SamplingSubmission


def ensure_department(db: Session, name: str) -> Department | None:
    """代码表出现新课室名时，自动在部门/课室里建同名启用项（已存在则复用）。"""
    name = (name or "").strip()
    if not name:
        return None
    existing = db.query(Department).filter(Department.name == name).first()
    if existing:
        if not existing.active:
            existing.active = True
        return existing
    max_sort = db.query(Department.sort_order).order_by(Department.sort_order.desc()).first()
    sort_order = (max_sort[0] + 1) if max_sort and max_sort[0] is not None else 0
    dept = Department(name=name, sort_order=sort_order, active=True)
    db.add(dept)
    db.flush()
    log(f"[department_sync] ensure department 「{name}」")
    return dept


def _rename_permission_dept(db: Session, old_name: str, new_name: str) -> int:
    changed = 0
    for member in db.query(ProjectMember).all():
        perms = dict(member.permissions or {})
        if perms.get("dept") == old_name:
            perms["dept"] = new_name
            member.permissions = perms
            changed += 1
    return changed


def _rename_submission_dept(db: Session, old_name: str, new_name: str) -> int:
    return (
        db.query(SamplingSubmission)
        .filter(SamplingSubmission.department == old_name)
        .update({SamplingSubmission.department: new_name}, synchronize_session=False)
    )


def _rename_exception_owner_dept(db: Session, old_name: str, new_name: str) -> int:
    return (
        db.query(SamplingException)
        .filter(SamplingException.owner_dept == old_name)
        .update({SamplingException.owner_dept: new_name}, synchronize_session=False)
    )


def _rename_code_table_classroom(
    db: Session,
    old_name: str,
    new_name: str,
    *,
    exclude_wid: str | None = None,
) -> int:
    """把各抽检项目代码表里的「课室 / 课室_2」旧名改成新名。exclude_wid 表示当前已改过的工作簿。"""
    from . import store

    projects = (
        db.query(Project).filter(Project.name.like("%抽检%")).all()
        or db.query(Project).all()
    )
    touched = 0
    for project in projects:
        wid = project.project_id
        if exclude_wid and wid == exclude_wid:
            continue
        item = store.get(wid, db)
        if not item:
            continue
        frames = item.get("frames") or {}
        changed_sheets: list[str] = []
        for sheet_name, df in list(frames.items()):
            if df is None or getattr(df, "empty", True):
                continue
            local = False
            for col in ("课室", "课室_2", "送检单位"):
                if col not in df.columns:
                    continue
                mask = df[col].astype(str).str.strip() == old_name
                if not mask.any():
                    continue
                df = df.copy()
                df.loc[mask, col] = new_name
                frames[sheet_name] = df
                local = True
            if local:
                changed_sheets.append(sheet_name)
                store.update_sheet_data(wid, sheet_name, frames[sheet_name], db=db)
        if changed_sheets:
            touched += 1
            log(f"[department_sync] code table wid={wid} sheets={changed_sheets} 「{old_name}」→「{new_name}」")
    return touched


def sync_classroom_rename(
    db: Session,
    old_name: str,
    new_name: str,
    *,
    exclude_wid: str | None = None,
    sync_code_tables: bool = True,
) -> dict[str, Any]:
    """
    课室改名时统一改：部门名、权限 dept、送检单 department、异常责任单位、代码表课室。
    """
    old_name = (old_name or "").strip()
    new_name = (new_name or "").strip()
    if not old_name or not new_name or old_name == new_name:
        return {"skipped": True}

    old_dept = db.query(Department).filter(Department.name == old_name).first()
    new_dept = db.query(Department).filter(Department.name == new_name).first()
    dept_action = "none"
    if old_dept and not new_dept:
        old_dept.name = new_name
        dept_action = "renamed"
    elif not old_dept and not new_dept:
        ensure_department(db, new_name)
        dept_action = "created"
    elif old_dept and new_dept and old_dept.id != new_dept.id:
        # 新旧都在部门表：引用迁到新名，旧部门保留（可手停用）
        dept_action = "merged_refs"
        if not new_dept.active:
            new_dept.active = True
    else:
        dept_action = "kept"

    perm_n = _rename_permission_dept(db, old_name, new_name)
    sub_n = _rename_submission_dept(db, old_name, new_name)
    exc_n = _rename_exception_owner_dept(db, old_name, new_name)
    code_n = 0
    if sync_code_tables:
        code_n = _rename_code_table_classroom(db, old_name, new_name, exclude_wid=exclude_wid)

    log(
        f"[department_sync] rename 「{old_name}」→「{new_name}」 "
        f"dept={dept_action} perms={perm_n} subs={sub_n} exceptions={exc_n} code_projects={code_n}"
    )
    return {
        "old": old_name,
        "new": new_name,
        "department": dept_action,
        "permissions": perm_n,
        "submissions": sub_n,
        "exceptions": exc_n,
        "code_projects": code_n,
    }


def classroom_in_use(db: Session, name: str) -> dict[str, int]:
    """删除部门前检查：送检单 / 权限范围是否还挂着这个名字。"""
    name = (name or "").strip()
    if not name:
        return {"submissions": 0, "permissions": 0, "exceptions": 0}
    submissions = (
        db.query(SamplingSubmission).filter(SamplingSubmission.department == name).count()
    )
    exceptions = db.query(SamplingException).filter(SamplingException.owner_dept == name).count()
    permissions = 0
    for member in db.query(ProjectMember).all():
        if (member.permissions or {}).get("dept") == name:
            permissions += 1
    return {"submissions": submissions, "permissions": permissions, "exceptions": exceptions}
