# HOST=Windows PowerShell Script
$basePath = "$HOME\Desktop\pose-app"

# 1. Create Directory Structure
New-Item -ItemType Directory -Force -Path "$basePath" | Out-Null
New-Item -ItemType Directory -Force -Path "$basePath\public" | Out-Null
New-Item -ItemType Directory -Force -Path "$basePath\src" | Out-Null
New-Item -ItemType Directory -Force -Path "$basePath\src\components" | Out-Null
New-Item -ItemType Directory -Force -Path "$basePath\src\services" | Out-Null

Write-Host "Created folders at $basePath..." -ForegroundColor Green

# 2. Define File Contents

# package.json
$packageJson = @'
{
  "name": "pose-guide-app",
  "private": true,
  "version": "0.0.0",
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "tsc && vite build",
    "preview": "vite preview"
  },
  "dependencies": {
    "@google/genai": "^1.30.0",
    "lucide-react": "^0.344.0",
    "react": "^18.2.0",
    "react-dom": "^18.2.0"
  },
  "devDependencies": {
    "@types/react": "^18.2.66",
    "@types/react-dom": "^18.2.22",
    "@vitejs/plugin-react": "^4.2.1",
    "autoprefixer": "^10.4.19",
    "postcss": "^8.4.38",
    "tailwindcss": "^3.4.3",
    "typescript": "^5.2.2",
    "vite": "^5.2.0",
    "vite-plugin-pwa": "^0.19.2"
  }
}
'@

# tsconfig.json
$tsConfig = @'
{
  "compilerOptions": {
    "target": "ES2020",
    "useDefineForClassFields": true,
    "lib": ["ES2020", "DOM", "DOM.Iterable"],
    "module": "ESNext",
    "skipLibCheck": true,
    "moduleResolution": "bundler",
    "allowImportingTsExtensions": true,
    "resolveJsonModule": true,
    "isolatedModules": true,
    "noEmit": true,
    "jsx": "react-jsx",
    "strict": true,
    "noUnusedLocals": false,
    "noUnusedParameters": false,
    "noFallthroughCasesInSwitch": true
  },
  "include": ["src"]
}
'@

# vite.config.ts
$viteConfig = @'
import { defineConfig, loadEnv } from "vite";
import react from "@vitejs/plugin-react";
import { VitePWA } from "vite-plugin-pwa";

export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), "");
  return {
    plugins: [
      react(),
      VitePWA({
        registerType: "autoUpdate",
        includeAssets: ["favicon.ico", "apple-touch-icon.png", "mask-icon.svg"],
        manifest: {
          name: "PoseGuide AI",
          short_name: "PoseGuide",
          description: "Professional AI photography pose guide and generator assistant.",
          theme_color: "#020617",
          background_color: "#020617",
          display: "standalone",
          scope: "/",
          start_url: "/",
          orientation: "portrait",
          icons: [
            {
              src: "pwa-192x192.png",
              sizes: "192x192",
              type: "image/png"
            },
            {
              src: "pwa-512x512.png",
              sizes: "512x512",
              type: "image/png"
            }
          ]
        }
      })
    ],
    define: {
      "process.env.API_KEY": JSON.stringify(env.API_KEY)
    }
  };
});
'@

# tailwind.config.js
$tailwindConfig = @'
/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,ts,jsx,tsx}",
  ],
  theme: {
    extend: {},
  },
  plugins: [],
}
'@

# postcss.config.js
$postcssConfig = @'
export default {
  plugins: {
    tailwindcss: {},
    autoprefixer: {},
  },
}
'@

# index.html
$indexHtml = @'
<!DOCTYPE html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no, viewport-fit=cover" />
    <meta name="theme-color" content="#020617" />
    <title>PoseGuide AI</title>
    <link rel="manifest" href="/manifest.json" />
  </head>
  <body>
    <div id="root"></div>
    <script type="module" src="/src/index.tsx"></script>
  </body>
</html>
'@

# src/index.css
$indexCss = @'
@tailwind base;
@tailwind components;
@tailwind utilities;

body {
  background-color: #020617;
  color: #f8fafc;
  margin: 0;
  padding-top: env(safe-area-inset-top);
  padding-bottom: env(safe-area-inset-bottom);
}
'@

# src/index.tsx
$indexTsx = @'
import React from "react";
import ReactDOM from "react-dom/client";
import App from "./App";
import "./index.css";

const rootElement = document.getElementById("root");
if (!rootElement) {
  throw new Error("Could not find root element to mount to");
}

const root = ReactDOM.createRoot(rootElement);
root.render(
  <React.StrictMode>
    <App />
  </React.StrictMode>
);
'@

# src/types.ts
$typesTs = @'
export interface ImageAsset {
  file: File | null;
  previewUrl: string | null;
  base64: string | null;
  mimeType: string;
}

export interface GeneratedImage {
  id: string;
  url: string;
  timestamp: number;
  promptUsed: string;
  tips: string;
  title: string;
}

export interface AppState {
  poseImage: ImageAsset;
  backgroundImage: ImageAsset;
  props: ImageAsset[];
  isGenerating: boolean;
  generatedImages: GeneratedImage[];
  error: string | null;
}
'@

# src/services/geminiService.ts
$geminiService = @'
import { GoogleGenAI } from "@google/genai";
import { ImageAsset } from "../types";

const ai = new GoogleGenAI({ apiKey: process.env.API_KEY });

export const generatePoseImage = async (
  refImage: ImageAsset,
  bgImage: ImageAsset,
  propImages: ImageAsset[],
  poseDescription: string,
  stylingDirections: string,
  shotType: string
): Promise<string> => {
  if (!refImage.base64) {
    throw new Error("Reference image is required.");
  }

  const modelName = "gemini-2.5-flash-image";
  const validProps = propImages.filter(p => p.base64);

  let prompt = "Generate a high-quality, photorealistic image. ";
  prompt += "Subject: A model with similar physical characteristics to the person in the provided reference image (labeled Subject). ";

  prompt += "Clothing & Props Logic: Analyze the images labeled Prop carefully. ";
  if (validProps.length > 0) {
      prompt += "CRITICAL INSTRUCTION: If any uploaded Prop image is an article of clothing (e.g., a dress, shirt, jacket, hat, or suit), the subject MUST BE WEARING IT in the generated image. This takes priority over the original outfit. If the prop is an accessory or object (e.g., bag, phone, cup), the subject should be holding or interacting with it naturally. ";
  }
  prompt += "If no clothing props are provided, the subject must wear the EXACT same clothing/outfit as seen in the reference image (labeled Subject), unless the Style/Atmosphere instructions explicitly describe a new outfit. ";
  
  prompt += `Framing: ${shotType}. Ensure the composition strictly adheres to this framing. `;
  prompt += `Action/Pose: ${poseDescription}. `;
  
  if (stylingDirections && stylingDirections.trim() !== "") {
    prompt += `Style/Atmosphere: ${stylingDirections}. `;
  }

  if (bgImage.base64) {
    prompt += "Background: Place the subject in the environment shown in the reference image labeled Background. Match the lighting and perspective. ";
  } else {
    prompt += "Background: A clean, professional photography studio with dramatic lighting appropriate for the pose. ";
  }

  prompt += "Quality: 4k, highly detailed, cinematic lighting, photorealistic texture.";

  const parts: any[] = [];

  parts.push({
    inlineData: {
      data: refImage.base64,
      mimeType: refImage.mimeType,
    },
  });

  if (bgImage.base64) {
    parts.push({
      inlineData: {
        data: bgImage.base64,
        mimeType: bgImage.mimeType,
      },
    });
  }

  validProps.forEach((prop) => {
    parts.push({
      inlineData: {
        data: prop.base64!,
        mimeType: prop.mimeType,
      },
    });
  });

  parts.push({ text: prompt });

  try {
    const response = await ai.models.generateContent({
      model: modelName,
      contents: {
        parts: parts,
      },
    });

    const candidates = response.candidates;
    if (!candidates || candidates.length === 0) {
      throw new Error("No content generated.");
    }

    const imagePart = candidates[0].content.parts.find((part: any) => part.inlineData);

    if (imagePart && imagePart.inlineData) {
      return `data:${imagePart.inlineData.mimeType};base64,${imagePart.inlineData.data}`;
    }
    
    throw new Error("No image found in the response.");

  } catch (error) {
    console.error("Gemini API Error:", error);
    throw error;
  }
};

export const fileToBase64 = (file: File): Promise<string> => {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.readAsDataURL(file);
    reader.onload = () => {
      const result = reader.result as string;
      const base64 = result.split(",")[1];
      resolve(base64);
    };
    reader.onerror = error => reject(error);
  });
};
'@

# src/components/ImageUploader.tsx
$imageUploader = @'
import React, { useRef, useState, useEffect } from "react";
import { Upload, X, Camera, Image as ImageIcon } from "lucide-react";
import { ImageAsset } from "../types";
import { fileToBase64 } from "../services/geminiService";

interface ImageUploaderProps {
  label: string;
  imageAsset: ImageAsset;
  onChange: (asset: ImageAsset) => void;
  required?: boolean;
  className?: string;
  compact?: boolean;
}

const ImageUploader: React.FC<ImageUploaderProps> = ({ 
  label, 
  imageAsset, 
  onChange, 
  required = false,
  className = "",
  compact = false
}) => {
  const fileInputRef = useRef<HTMLInputElement>(null);
  const videoRef = useRef<HTMLVideoElement>(null);
  const [isCameraOpen, setIsCameraOpen] = useState(false);
  const streamRef = useRef<MediaStream | null>(null);

  useEffect(() => {
    return () => {
      stopCamera();
    };
  }, []);

  const handleFileChange = async (e: React.ChangeEvent<HTMLInputElement>) => {
    if (e.target.files && e.target.files[0]) {
      const file = e.target.files[0];
      try {
        const base64 = await fileToBase64(file);
        const previewUrl = URL.createObjectURL(file);
        onChange({
          file,
          previewUrl,
          base64,
          mimeType: file.type,
        });
      } catch (err) {
        console.error("Error processing file", err);
      }
    }
  };

  const handleClear = () => {
    if (imageAsset.previewUrl && imageAsset.previewUrl.startsWith("blob:")) {
      URL.revokeObjectURL(imageAsset.previewUrl);
    }
    if (fileInputRef.current) {
      fileInputRef.current.value = "";
    }
    onChange({
      file: null,
      previewUrl: null,
      base64: null,
      mimeType: "",
    });
  };

  const triggerUpload = () => {
    fileInputRef.current?.click();
  };

  const startCamera = async () => {
    try {
      setIsCameraOpen(true);
      const stream = await navigator.mediaDevices.getUserMedia({ 
        video: { facingMode: "user" } 
      });
      streamRef.current = stream;
      if (videoRef.current) {
        videoRef.current.srcObject = stream;
      }
    } catch (err) {
      console.error("Error accessing camera:", err);
      setIsCameraOpen(false);
      alert("Could not access camera. Please check permissions.");
    }
  };

  const stopCamera = () => {
    if (streamRef.current) {
      streamRef.current.getTracks().forEach(track => track.stop());
      streamRef.current = null;
    }
    setIsCameraOpen(false);
  };

  const capturePhoto = () => {
    if (videoRef.current) {
      const video = videoRef.current;
      const canvas = document.createElement("canvas");
      canvas.width = video.videoWidth;
      canvas.height = video.videoHeight;
      const ctx = canvas.getContext("2d");
      if (ctx) {
        ctx.drawImage(video, 0, 0, canvas.width, canvas.height);
        const dataUrl = canvas.toDataURL("image/jpeg");
        const base64 = dataUrl.split(",")[1];
        stopCamera();
        onChange({
          file: null,
          previewUrl: dataUrl,
          base64: base64,
          mimeType: "image/jpeg"
        });
      }
    }
  };

  return (
    <div className={`flex flex-col gap-2 w-full ${className}`}>
      <label className="text-sm font-medium text-slate-300 flex items-center gap-2 truncate">
        {label}
        {required && <span className="text-rose-500 text-xs">*</span>}
      </label>
      <div className={`relative w-full rounded-xl border-2 border-dashed transition-all duration-300 flex flex-col items-center justify-center overflow-hidden group ${compact ? "h-32" : "h-48"} ${imageAsset.previewUrl ? "border-indigo-500/50 bg-slate-800" : "border-slate-600 bg-slate-900"}`}>
        {isCameraOpen ? (
          <div className="absolute inset-0 w-full h-full bg-black flex flex-col">
            <video ref={videoRef} autoPlay playsInline muted className="w-full h-full object-cover" />
            <div className="absolute bottom-4 left-0 right-0 flex justify-center items-center gap-4">
               <button onClick={stopCamera} className="p-2 rounded-full bg-slate-800/80 text-white hover:bg-slate-700"><X size={20} /></button>
               <button onClick={capturePhoto} className="p-4 rounded-full bg-white border-4 border-indigo-500 shadow-lg hover:scale-105 transition-transform" />
            </div>
          </div>
        ) : imageAsset.previewUrl ? (
          <>
            <img src={imageAsset.previewUrl} alt={label} className="w-full h-full object-cover" />
            <div className="absolute inset-0 bg-black/50 opacity-0 group-hover:opacity-100 transition-opacity flex items-center justify-center gap-2">
              <button onClick={(e) => { e.stopPropagation(); handleClear(); }} className="p-2 bg-rose-500 text-white rounded-full hover:bg-rose-600 transition-colors shadow-lg"><X size={16} /></button>
            </div>
          </>
        ) : (
          <div className="flex flex-col items-center gap-3 text-slate-400 w-full h-full justify-center px-2">
            <input type="file" ref={fileInputRef} onChange={handleFileChange} accept="image/*" className="hidden" />
            {!compact ? (
              <div className="flex gap-3">
                <button onClick={triggerUpload} className="flex flex-col items-center justify-center w-24 h-24 rounded-lg bg-slate-800 hover:bg-slate-700 hover:text-indigo-300 transition-colors gap-2 border border-slate-700 hover:border-indigo-500/50"><Upload size={24} /><span className="text-xs font-medium">Upload</span></button>
                <div className="w-px h-24 bg-slate-800/50 mx-1" />
                <button onClick={startCamera} className="flex flex-col items-center justify-center w-24 h-24 rounded-lg bg-slate-800 hover:bg-slate-700 hover:text-indigo-300 transition-colors gap-2 border border-slate-700 hover:border-indigo-500/50"><Camera size={24} /><span className="text-xs font-medium">Camera</span></button>
              </div>
            ) : (
              <div className="flex w-full h-full">
                <button onClick={triggerUpload} className="flex-1 flex flex-col items-center justify-center hover:bg-slate-800 transition-colors gap-1 group/btn"><ImageIcon size={20} className="group-hover/btn:text-indigo-300" /><span className="text-[10px]">File</span></button>
                <div className="w-px bg-slate-800 h-full" />
                <button onClick={startCamera} className="flex-1 flex flex-col items-center justify-center hover:bg-slate-800 transition-colors gap-1 group/btn"><Camera size={20} className="group-hover/btn:text-indigo-300" /><span className="text-[10px]">Cam</span></button>
              </div>
            )}
          </div>
        )}
      </div>
    </div>
  );
};
export default ImageUploader;
'@

# src/components/PropSelector.tsx
$propSelector = @'
import React from "react";
import ImageUploader from "./ImageUploader";
import { ImageAsset } from "../types";

interface PropSelectorProps {
  props: ImageAsset[];
  onChange: (props: ImageAsset[]) => void;
}

const PropSelector: React.FC<PropSelectorProps> = ({ props, onChange }) => {
  const handleUpdate = (index: number, asset: ImageAsset) => {
    const newProps = [...props];
    newProps[index] = asset;
    onChange(newProps);
  };

  return (
    <div className="flex flex-col gap-3 w-full">
      <label className="text-sm font-medium text-slate-300 flex items-center gap-2">
        Props <span className="text-slate-500 text-xs">(Upload up to 3)</span>
      </label>
      <div className="grid grid-cols-3 gap-3">
        {props.map((prop, index) => (
          <ImageUploader 
            key={index}
            label={`Prop ${index + 1}`}
            imageAsset={prop}
            onChange={(asset) => handleUpdate(index, asset)}
            compact={true}
          />
        ))}
      </div>
    </div>
  );
};
export default PropSelector;
'@

# src/App.tsx
$appTsx = @'
import React, { useState, useEffect } from "react";
import { Aperture, Sparkles, Download, Loader2, AlertCircle, Grid2X2, Lightbulb, Palette, ScanFace, User, PersonStanding, X, ChevronLeft, ChevronRight, Maximize2, Share2 } from "lucide-react";
import ImageUploader from "./components/ImageUploader";
import PropSelector from "./components/PropSelector";
import { generatePoseImage } from "./services/geminiService";
import { ImageAsset, GeneratedImage } from "./types";

const emptyAsset: ImageAsset = { file: null, previewUrl: null, base64: null, mimeType: "" };

interface PoseConfig { title: string; prompt: string; tips: string; }

const POSE_VARIATIONS: PoseConfig[] = [
  { title: "The Power Stance", prompt: "Standing confidently, looking at camera, power pose, strong posture", tips: "Stand tall with feet shoulder-width apart. Shift your weight to your back leg." },
  { title: "Casual Seated", prompt: "Sitting casually, relaxed posture, looking away, candid style", tips: "Sit on the edge of the seat to elongate your legs. Lean slightly forward." },
  { title: "Motion & Energy", prompt: "Dynamic action pose, in motion, walking or turning, hair movement", tips: "Create movement by walking towards the camera or spinning slowly." },
  { title: "Emotive Portrait", prompt: "Artistic portrait, focusing on expression, dramatic lighting", tips: "Focus on your eyes. Part your lips slightly to relax your jaw." },
  { title: "Prop Interaction", prompt: "Candid lifestyle pose, natural interaction with props", tips: "Don''t just hold the prop; use it. If it''s a bag, swing it." },
  { title: "The Fashion Angle", prompt: "High fashion shot, dramatic stance, interesting angles", tips: "Create triangles with your limbs—hand on hip, bent knee." }
];

const SHOT_TYPES = [
  { id: "full-body", label: "Full Body", icon: PersonStanding },
  { id: "half-body", label: "Half Body", icon: User },
  { id: "head-shot", label: "Headshot", icon: ScanFace },
];

const App: React.FC = () => {
  const [refImage, setRefImage] = useState<ImageAsset>(emptyAsset);
  const [bgImage, setBgImage] = useState<ImageAsset>(emptyAsset);
  const [props, setProps] = useState<ImageAsset[]>([emptyAsset, emptyAsset, emptyAsset]);
  const [stylingDirections, setStylingDirections] = useState("");
  const [shotType, setShotType] = useState("Full Body");
  const [isGenerating, setIsGenerating] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [generatedImages, setGeneratedImages] = useState<GeneratedImage[]>([]);
  const [selectedImageIndex, setSelectedImageIndex] = useState<number | null>(null);

  useEffect(() => {
    const handleKeyDown = (e: KeyboardEvent) => {
      if (selectedImageIndex === null) return;
      if (e.key === "ArrowLeft") navigateLightbox("prev");
      else if (e.key === "ArrowRight") navigateLightbox("next");
      else if (e.key === "Escape") setSelectedImageIndex(null);
    };
    window.addEventListener("keydown", handleKeyDown);
    return () => window.removeEventListener("keydown", handleKeyDown);
  }, [selectedImageIndex, generatedImages.length]);

  const handleGenerate = async () => {
    if (!refImage.base64) { setError("Please upload a subject reference image first."); return; }
    setIsGenerating(true); setError(null); setGeneratedImages([]);
    
    const placeholders = POSE_VARIATIONS.map((pose, i) => ({
      id: `pending-${i}`, url: "", timestamp: Date.now(), promptUsed: pose.prompt, title: pose.title, tips: pose.tips
    }));
    setGeneratedImages(placeholders);

    try {
      const promises = POSE_VARIATIONS.map(async (poseConfig, index) => {
        try {
          const base64Result = await generatePoseImage(refImage, bgImage, props, poseConfig.prompt, stylingDirections, shotType);
          const newImage: GeneratedImage = {
            id: crypto.randomUUID(), url: base64Result, timestamp: Date.now(), promptUsed: poseConfig.prompt, title: poseConfig.title, tips: poseConfig.tips
          };
          setGeneratedImages(prev => prev.map((img, i) => i === index ? newImage : img));
          return newImage;
        } catch (e) { console.error(`Failed to generate variation ${index}`, e); return null; }
      });
      await Promise.all(promises);
    } catch (err: any) { setError(err.message || "Failed."); } finally { setIsGenerating(false); }
  };

  const handleDownload = (url: string, index: number) => {
    const link = document.createElement("a"); link.href = url; link.download = `pose-${index + 1}.png`;
    document.body.appendChild(link); link.click(); document.body.removeChild(link);
  };

  const navigateLightbox = (direction: "next" | "prev", e?: React.MouseEvent) => {
    e?.stopPropagation(); if (selectedImageIndex === null) return;
    let newIndex = direction === "next" ? selectedImageIndex + 1 : selectedImageIndex - 1;
    if (newIndex >= generatedImages.length) newIndex = 0;
    if (newIndex < 0) newIndex = generatedImages.length - 1;
    setSelectedImageIndex(newIndex);
  };

  const handleShare = async () => {
    const shareData = { title: "PoseGuide AI", text: "Check out this AI Pose Guide app!", url: window.location.href };
    try { if (navigator.share) await navigator.share(shareData); else { await navigator.clipboard.writeText(window.location.href); alert("Copied link!"); } } catch (err) { console.log(err); }
  };

  return (
    <div className="min-h-screen text-slate-100 selection:bg-indigo-500 selection:text-white font-sans relative">
      <div className="fixed inset-0 bg-slate-950 -z-50" />
      <div className="fixed inset-0 bg-[radial-gradient(ellipse_at_top,_var(--tw-gradient-stops))] from-indigo-950/20 via-slate-950/0 -z-50 pointer-events-none" />

      {selectedImageIndex !== null && (
        <div className="fixed inset-0 z-[100] bg-black/95 backdrop-blur-sm flex items-center justify-center animate-in fade-in duration-200" onClick={() => setSelectedImageIndex(null)}>
          <button onClick={() => setSelectedImageIndex(null)} className="absolute top-6 right-6 text-slate-400 hover:text-white p-2 hover:bg-white/10 rounded-full z-10"><X size={32} /></button>
          <button onClick={(e) => navigateLightbox("prev", e)} className="absolute left-4 md:left-8 p-3 text-slate-400 hover:text-white hover:bg-white/10 rounded-full z-10 hidden md:block"><ChevronLeft size={40} /></button>
          <button onClick={(e) => navigateLightbox("next", e)} className="absolute right-4 md:right-8 p-3 text-slate-400 hover:text-white hover:bg-white/10 rounded-full z-10 hidden md:block"><ChevronRight size={40} /></button>
          <div className="max-w-7xl max-h-screen w-full h-full p-4 md:p-12 flex flex-col items-center justify-center relative" onClick={(e) => e.stopPropagation()}>
            {generatedImages[selectedImageIndex].url ? (
               <img src={generatedImages[selectedImageIndex].url} alt={generatedImages[selectedImageIndex].title} className="max-h-[85vh] max-w-full object-contain rounded-lg shadow-2xl shadow-black" />
            ) : <div className="w-full h-[50vh] flex flex-col items-center justify-center text-indigo-400 gap-4"><Loader2 className="animate-spin w-12 h-12" /><p>Generating...</p></div>}
            <div className="absolute bottom-8 left-0 right-0 flex justify-center pointer-events-none">
              <div className="bg-black/60 backdrop-blur-md p-6 rounded-2xl max-w-2xl mx-4 text-center border border-white/10 shadow-xl pointer-events-auto">
                <h3 className="text-xl font-bold text-white mb-2">{generatedImages[selectedImageIndex].title}</h3>
                <p className="text-slate-300 text-sm leading-relaxed">{generatedImages[selectedImageIndex].tips}</p>
                {generatedImages[selectedImageIndex].url && <button onClick={() => handleDownload(generatedImages[selectedImageIndex].url, selectedImageIndex)} className="mt-4 px-4 py-2 bg-indigo-600 hover:bg-indigo-500 text-white rounded-lg text-sm font-medium inline-flex items-center gap-2"><Download size={16} /> Download</button>}
              </div>
            </div>
          </div>
        </div>
      )}

      <header className="sticky top-0 z-50 backdrop-blur-xl bg-slate-950/80 border-b border-slate-800/50">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 h-16 flex items-center justify-between">
          <div className="flex items-center gap-3"><div className="bg-gradient-to-tr from-indigo-500 to-purple-500 p-2 rounded-lg"><Aperture size={24} className="text-white" /></div><h1 className="text-xl font-bold bg-clip-text text-transparent bg-gradient-to-r from-white to-slate-400">PoseGuide AI</h1></div>
          <div className="flex items-center gap-3"><div className="text-xs font-medium px-3 py-1 rounded-full bg-indigo-500/10 text-indigo-400 border border-indigo-500/20 hidden sm:block">Gemini 2.5 Flash Image</div><button onClick={handleShare} className="p-2 text-slate-400 hover:text-white hover:bg-white/10 rounded-full transition-colors flex items-center gap-2"><Share2 size={20} /><span className="text-xs font-medium sm:hidden">Share</span></button></div>
        </div>
      </header>

      <main className="max-w-7xl mx-auto px-4 sm:px-6 py-8">
        <div className="grid lg:grid-cols-12 gap-8 h-full">
          <div className="lg:col-span-4 space-y-6">
            <div className="bg-slate-900/50 border border-slate-800 rounded-2xl p-6 space-y-8 shadow-xl shadow-black/20 sticky top-24">
              <div className="space-y-3"><h2 className="text-lg font-semibold flex items-center gap-2 text-indigo-300"><span className="flex items-center justify-center w-6 h-6 rounded-full bg-indigo-900/50 text-indigo-400 text-xs font-bold">1</span>Subject Image</h2><ImageUploader label="Upload Subject" imageAsset={refImage} onChange={setRefImage} required /><p className="text-xs text-slate-500">The person in this photo will be the model.</p></div>
              <div className="h-px bg-slate-800/50" />
              <div className="space-y-3"><h2 className="text-lg font-semibold flex items-center gap-2 text-indigo-300"><span className="flex items-center justify-center w-6 h-6 rounded-full bg-indigo-900/50 text-indigo-400 text-xs font-bold">2</span>Background</h2><ImageUploader label="Background (Optional)" imageAsset={bgImage} onChange={setBgImage} compact /></div>
              <div className="h-px bg-slate-800/50" />
              <div className="space-y-3"><h2 className="text-lg font-semibold flex items-center gap-2 text-indigo-300"><span className="flex items-center justify-center w-6 h-6 rounded-full bg-indigo-900/50 text-indigo-400 text-xs font-bold">3</span>Props & Wardrobe</h2><PropSelector props={props} onChange={setProps} /></div>
              <div className="h-px bg-slate-800/50" />
              <div className="space-y-3"><h2 className="text-lg font-semibold flex items-center gap-2 text-indigo-300"><span className="flex items-center justify-center w-6 h-6 rounded-full bg-indigo-900/50 text-indigo-400 text-xs font-bold">4</span>Framing</h2><div className="grid grid-cols-3 gap-2">{SHOT_TYPES.map((type) => (<button key={type.id} onClick={() => setShotType(type.label)} className={`flex flex-col items-center justify-center py-3 px-2 rounded-xl gap-2 border transition-all ${shotType === type.label ? "bg-indigo-600 border-indigo-400 text-white shadow-lg shadow-indigo-900/50" : "bg-slate-800 border-slate-700 text-slate-400 hover:bg-slate-700"}`}><type.icon size={20} /><span className="text-xs font-medium">{type.label}</span></button>))}</div></div>
              <div className="h-px bg-slate-800/50" />
              <div className="space-y-3"><h2 className="text-lg font-semibold flex items-center gap-2 text-indigo-300"><span className="flex items-center justify-center w-6 h-6 rounded-full bg-indigo-900/50 text-indigo-400 text-xs font-bold">5</span>Styling</h2><div className="relative"><textarea value={stylingDirections} onChange={(e) => setStylingDirections(e.target.value)} placeholder="E.g., 'Cinematic lighting'..." className="w-full bg-slate-800 border-slate-700 rounded-xl p-3 text-sm text-slate-200 h-24" /><Palette size={16} className="absolute top-3 right-3 text-slate-500" /></div></div>
              <button onClick={handleGenerate} disabled={isGenerating} className={`w-full py-4 rounded-xl font-bold text-lg shadow-lg transition-all flex items-center justify-center gap-2 ${isGenerating ? "bg-slate-700 text-slate-400 cursor-not-allowed" : "bg-gradient-to-r from-indigo-600 to-purple-600 hover:from-indigo-500 text-white"}`}>{isGenerating ? <><Loader2 className="animate-spin" />Generating...</> : <><Sparkles className="fill-indigo-200" />Generate Poses</>}</button>
              {error && <div className="p-4 bg-rose-500/10 border border-rose-500/20 rounded-xl flex items-start gap-3 text-rose-400 text-sm"><AlertCircle size={18} className="shrink-0 mt-0.5" /><p>{error}</p></div>}
            </div>
          </div>
          <div className="lg:col-span-8 space-y-6">
            <div className="flex items-center justify-between mb-2"><h2 className="text-2xl font-bold text-white flex items-center gap-2"><Grid2X2 className="text-indigo-400" />Generated Variations</h2></div>
            {generatedImages.length === 0 ? (
              <div className="h-[600px] border-2 border-dashed border-slate-800 rounded-3xl flex flex-col items-center justify-center text-slate-500 gap-4 bg-slate-900/20"><div className="w-20 h-20 rounded-full bg-slate-800/50 flex items-center justify-center"><Sparkles size={40} className="text-slate-700" /></div><p>Upload subject & generate</p></div>
            ) : (
              <div className="grid md:grid-cols-2 gap-6">{generatedImages.map((image, index) => (<div key={image.id} onClick={() => openLightbox(index)} className={`bg-slate-800/50 rounded-2xl border border-slate-700/50 overflow-hidden flex flex-col shadow-lg group ${image.url ? "cursor-pointer" : "cursor-default"}`}><div className="relative aspect-[3/4] bg-slate-900 overflow-hidden">{image.url ? <img src={image.url} alt={image.title} className="w-full h-full object-cover transition-transform duration-700 group-hover:scale-105" /> : <div className="w-full h-full flex flex-col items-center justify-center text-indigo-400 gap-3 animate-pulse"><Loader2 className="animate-spin w-8 h-8" /><span className="text-xs font-medium tracking-wider">RENDERING...</span></div>}{image.url && <div className="absolute inset-0 bg-black/20 opacity-0 group-hover:opacity-100 transition-opacity flex items-center justify-center"><div className="bg-black/50 backdrop-blur-sm text-white px-4 py-2 rounded-full flex items-center gap-2