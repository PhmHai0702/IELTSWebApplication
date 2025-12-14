import React, { useState, useEffect } from "react";
import { useLocation, useNavigate } from "react-router-dom";
import AdminNavbar from "../../Components/Admin/AdminNavbar";
import * as SpeakingApi from "../../Services/SpeakingApi";
import * as UploadApi from "../../Services/UploadApi";
import ContentTextBox from "../../Components/Exam/ContentTextBox.jsx";
import styles from "./AddSpeaking.module.css";
import {
  Mic,
  CheckCircle,
  XCircle,
  Upload,
  Image as ImageIcon,
  Pencil,
  PlusCircle,
  ArrowLeft,
  Clock,
  MessageCircle,
} from "lucide-react";

export default function AddSpeaking() {
  const location = useLocation();
  const navigate = useNavigate();
  const exam = location.state?.exam;
  const skill = location.state?.skill;

  const [form, setForm] = useState({
    examId: exam?.examId ?? exam?.ExamId ?? "",
    speakingType: "Part 1",
    displayOrder: 1,
    questionsText: "", // Single textarea với nhiều dòng
    imageUrl: "",
    preparationTime: 60,
    speakingTime: 120,
    instructions: "",
  });

  const [status, setStatus] = useState({ icon: null, message: "" });
  const [uploading, setUploading] = useState(false);

  // Nếu có skill (edit mode) - Load tất cả questions của task cùng speakingType
  useEffect(() => {
    if (skill && exam?.examId) {
      const examId = skill.examId ?? exam?.examId;
      const speakingType = skill.speakingType ?? "Part 1";
      
      // Fetch tất cả questions cùng speakingType để edit toàn bộ task
      SpeakingApi.getByExam(examId)
        .then((allQuestions) => {
          const taskQuestions = Array.isArray(allQuestions)
            ? allQuestions
                .filter((q) => q.speakingType === speakingType)
                .sort((a, b) => (a.displayOrder ?? 9999) - (b.displayOrder ?? 9999))
            : [];
          
          // Combine tất cả questions thành textarea (mỗi dòng = 1 question)
          const questionsText = taskQuestions
            .map((q) => q.speakingQuestion || "")
            .filter((q) => q.trim())
            .join("\n");
          
          // Lấy thông tin từ question đầu tiên
          const firstQuestion = taskQuestions[0] || skill;
          
          setForm({
            examId: examId,
            speakingType: speakingType,
            displayOrder: firstQuestion.displayOrder ?? 1,
            questionsText: questionsText || skill.speakingQuestion || "",
            imageUrl: firstQuestion.imageUrl ?? skill.imageUrl ?? "",
            preparationTime: firstQuestion.preparationTime ?? skill.preparationTime ?? 60,
            speakingTime: firstQuestion.speakingTime ?? skill.speakingTime ?? 120,
            instructions: firstQuestion.instructions ?? skill.instructions ?? "",
          });
        })
        .catch((err) => {
          console.error("Failed to load task questions:", err);
          // Fallback to single question edit
          setForm({
            examId: skill.examId ?? exam?.examId,
            speakingType: skill.speakingType ?? "Part 1",
            displayOrder: skill.displayOrder ?? 1,
            questionsText: skill.speakingQuestion ?? "",
            imageUrl: skill.imageUrl ?? "",
            preparationTime: skill.preparationTime ?? 60,
            speakingTime: skill.speakingTime ?? 120,
            instructions: skill.instructions ?? "",
          });
        });
    }
  }, [skill, exam]);

  // Xử lý thay đổi trong form
  const handleChange = (e) => {
    const { name, value } = e.target;
    setForm({ ...form, [name]: value });
  };

  const handleSpeakingTypeChange = (e) => {
    const speakingType = e.target.value;
    let preparationTime = 60;
    let speakingTime = 120;
    let instructions = "";

    switch (speakingType) {
      case "Part 1":
        preparationTime = 0;
        speakingTime = 300;
        instructions =
          "Answer the questions naturally. Give detailed responses with examples.";
        break;
      case "Part 2":
        preparationTime = 60;
        speakingTime = 120;
        instructions =
          "You have 1 minute to prepare. Then speak for 1-2 minutes about the topic.";
        break;
      case "Part 3":
        preparationTime = 0;
        speakingTime = 300;
        instructions =
          "Discuss the topic in depth. Give your opinion and support it with examples.";
        break;
    }

    setForm({
      ...form,
      speakingType,
      preparationTime,
      speakingTime,
      instructions,
    });
  };

  // Split questions by newline and filter empty lines
  const getQuestionsArray = () => {
    return form.questionsText
      .split("\n")
      .map((q) => q.trim())
      .filter((q) => q.length > 0);
  };

  // Upload image
  const handleImageUpload = (e) => {
    const file = e.target.files[0];
    if (!file) return;
    setUploading(true);
    setStatus({ icon: <Upload size={16} />, message: "Uploading image..." });

    UploadApi.uploadImage(file)
      .then((res) => {
        setForm((prev) => ({ ...prev, imageUrl: res.url }));
        setStatus({
          icon: <CheckCircle color="green" size={16} />,
          message: "Image uploaded successfully!",
        });
      })
      .catch((err) => {
        console.error(err);
        setStatus({
          icon: <XCircle color="red" size={16} />,
          message: "Failed to upload image.",
        });
      })
      .finally(() => setUploading(false));
  };

  // Submit: gửi nhiều record cùng part
  const handleSubmit = async (e) => {
    e.preventDefault();

    const questionsArray = getQuestionsArray();
    if (questionsArray.length === 0) {
      setStatus({
        icon: <XCircle color="red" size={16} />,
        message: "Please enter at least one question.",
      });
      return;
    }

    const isEditing = Boolean(skill);

    const basePayload = {
      examId: form.examId,
      speakingType: form.speakingType,
      displayOrder: parseInt(form.displayOrder),
    };

    try {
      if (isEditing) {
        // UPDATE TOÀN BỘ TASK - Update tất cả questions cùng speakingType
        const examId = form.examId;
        const speakingType = form.speakingType;
        
        // Fetch tất cả questions hiện tại của task
        const existingQuestions = await SpeakingApi.getByExam(examId);
        const taskQuestions = Array.isArray(existingQuestions)
          ? existingQuestions.filter((q) => q.speakingType === speakingType)
          : [];
        
        // Update hoặc delete questions
        const newCount = questionsArray.length;
        const oldCount = taskQuestions.length;
        
        // Update existing questions
        for (let i = 0; i < Math.min(newCount, oldCount); i++) {
          await SpeakingApi.update(taskQuestions[i].speakingId, {
            ...basePayload,
            speakingQuestion: questionsArray[i],
            displayOrder: basePayload.displayOrder + i,
          });
        }
        
        // Add new questions if more than existing
        if (newCount > oldCount) {
          for (let i = oldCount; i < newCount; i++) {
            await SpeakingApi.add({
              ...basePayload,
              speakingQuestion: questionsArray[i],
              displayOrder: basePayload.displayOrder + i,
            });
          }
        }
        
        // Delete excess questions if fewer than existing
        if (newCount < oldCount) {
          for (let i = newCount; i < oldCount; i++) {
            await SpeakingApi.remove(taskQuestions[i].speakingId);
          }
        }
        
        setStatus({
          icon: <CheckCircle color="green" size={16} />,
          message: `Task ${speakingType} updated successfully! ${newCount} question(s).`,
        });
        setTimeout(() => navigate(-1), 1200);
        return;
      }

      // ADD NHIỀU CÂU (DEFAULT) - mỗi dòng = 1 question
      for (let i = 0; i < questionsArray.length; i++) {
        await SpeakingApi.add({
          ...basePayload,
          speakingQuestion: questionsArray[i],
          displayOrder: basePayload.displayOrder + i,
        });
      }

      setStatus({
        icon: <CheckCircle color="green" size={16} />,
        message: `Successfully added ${questionsArray.length} question(s)!`,
      });
      setTimeout(() => navigate(-1), 1200);
    } catch (err) {
      setStatus({
        icon: <XCircle color="red" size={16} />,
        message: "Failed to process request.",
      });
    }
  };

  return (
    <div className={styles.splitLayout}>
      <AdminNavbar />

      {/* ===== Left panel ===== */}
      <div className={styles.leftPanel}>
        <h2>
          <Mic size={22} style={{ marginRight: 6 }} />
          <PlusCircle size={18} style={{ marginRight: 6 }} /> Add Speaking for{" "}
          {exam?.examName || exam?.ExamName}
        </h2>

        <p className={styles.examInfo}>
          <strong>Exam:</strong> {exam?.examName || exam?.ExamName} (
          {exam?.examType || exam?.ExamType})
        </p>

        <form onSubmit={handleSubmit} className={styles.form}>
          {/* Speaking Type */}
          <div className={styles.group}>
            <label>Speaking Part</label>
            <select
              name="speakingType"
              value={form.speakingType}
              onChange={handleSpeakingTypeChange}
              required
            >
              <option value="Part 1">Part 1 - Introduction & Interview</option>
              <option value="Part 2">Part 2 - Individual Long Turn</option>
              <option value="Part 3">Part 3 - Two-way Discussion</option>
            </select>
          </div>

          {/* Display Order */}
          <div className={styles.group}>
            <label>Display Order (base)</label>
            <input
              type="number"
              name="displayOrder"
              value={form.displayOrder}
              onChange={handleChange}
              placeholder="Starting order number (e.g. 1)"
              required
            />
            <small className={styles.note}>
              Questions will auto-increment display order starting from this
              number
            </small>
          </div>

          {/* Instructions */}
          <ContentTextBox
            label="Instructions"
            value={form.instructions}
            onChange={(value) => setForm({ ...form, instructions: value })}
            rows={3}
            placeholder="Instructions for the speaking task..."
          />

          {/* MULTI QUESTIONS - Single textarea, each line = 1 question */}
          <ContentTextBox
            label="Questions (one per line)"
            value={form.questionsText}
            onChange={(value) => setForm({ ...form, questionsText: value })}
            rows={8}
            placeholder="Enter questions, one per line:&#10;Where are you from?&#10;Do you like living there?&#10;What do you like most about your hometown?"
          />
          <small className={styles.note} style={{ marginTop: "-10px", marginBottom: "10px", display: "block" }}>
            Each line will be treated as a separate question. Press Enter to create a new question.
          </small>

          {/* Upload & Submit */}
          <div className={styles.actionRow}>
            <div className={styles.uploadBox}>
              <input
                type="file"
                id="upload"
                accept="image/*"
                onChange={handleImageUpload}
                disabled={uploading}
              />
              <label htmlFor="upload" className={styles.uploadLabel}>
                <Upload size={18} />
                {uploading ? "Uploading..." : "Choose Image"}
              </label>
            </div>

            <button type="submit" className={styles.btnPrimary}>
              <PlusCircle size={16} style={{ marginRight: 6 }} /> Add All
              Questions
            </button>
          </div>
        </form>

        {status.message && (
          <p className={styles.status}>
            {status.icon}
            <span style={{ marginLeft: 6 }}>{status.message}</span>
          </p>
        )}

        <button className={styles.backBtn} onClick={() => navigate(-1)}>
          <ArrowLeft size={16} style={{ marginRight: 6 }} /> Back
        </button>
      </div>

      {/* ===== Right panel (Preview) ===== */}
      <div className={styles.rightPanel}>
        <h3>
          <ImageIcon size={18} style={{ marginRight: 6 }} />
          Preview
        </h3>

        <div className={styles.previewCard}>
          <div className={styles.previewHeader}>
            <Mic size={20} />
            <span>IELTS Speaking {form.speakingType}</span>
          </div>

          <div className={styles.previewContent}>
            <h4>Instructions</h4>
            <p>{form.instructions || "(Instructions will appear here)"}</p>

            <h4>Questions</h4>
            {getQuestionsArray().length > 0 ? (
              <ul style={{ margin: 0, paddingLeft: "1.5rem" }}>
                {getQuestionsArray().map((q, i) => (
                  <li key={i} style={{ marginBottom: "0.5rem", color: "#4b5563" }}>
                    {q}
                  </li>
                ))}
              </ul>
            ) : (
              <p style={{ color: "#9ca3af", fontStyle: "italic" }}>
                (Enter questions above, one per line)
              </p>
            )}
          </div>
        </div>

        {form.imageUrl ? (
          <img
            src={form.imageUrl}
            alt="Preview"
            className={styles.previewImage}
          />
        ) : (
          <p className={styles.placeholder}>No image uploaded yet.</p>
        )}
      </div>
    </div>
  );
}
