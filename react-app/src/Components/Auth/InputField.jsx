import React from "react";
import styles from "./InputField.module.css";

const InputField = ({ icon, type="text", placeholder, name, value, onChange, onBlur, onFocus, required = false, minLength, pattern, title, inputRef, disabled = false, readOnly = false }) => {
  // If disabled or readOnly and no onChange, provide a no-op handler to avoid React warning
  const handleChange = disabled || readOnly ? (e) => {} : onChange;
  
  return (
    <div className={styles.formGroup}>
      <div className={styles.inputWrapper}>
        {icon && <img src={icon} alt="" className={styles.inputIcon} />}
        <input
          ref={inputRef}
          className={icon ? styles.input : styles.inputNoIcon}
          type={type}
          name={name}
          value={value || ""}
          onChange={handleChange}
          onBlur={onBlur}
          onFocus={onFocus}
          placeholder={placeholder}
          required={required}
          minLength={minLength}
          pattern={pattern}
          title={title}
          disabled={disabled}
          readOnly={readOnly}
        />
      </div>
    </div>
  );
};

export default InputField;
